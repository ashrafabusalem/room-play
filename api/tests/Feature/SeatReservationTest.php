<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\RoomMember;
use App\Models\RoomSeat;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SeatReservationTest extends TestCase
{
    use RefreshDatabase;

    private User $host;
    private User $moderator;
    private User $guest;
    private Room $room;

    protected function setUp(): void
    {
        parent::setUp();
        [$this->host, $this->moderator, $this->guest] = User::factory()->count(3)->create()->all();
        $this->room = Room::create(['name' => 'Party', 'host_user_id' => $this->host->id]);
        foreach (['host' => $this->host, 'moderator' => $this->moderator, 'member' => $this->guest] as $role => $user) {
            RoomMember::create(['room_id' => $this->room->id, 'user_id' => $user->id, 'role' => $role, 'last_seen_at' => now()]);
        }
        foreach ([1, 2, 3] as $position) {
            RoomSeat::firstOrCreate(['room_id' => $this->room->id, 'position' => $position]);
        }
    }

    private function sit(User $user, int $position)
    {
        return $this->actingAs($user)->putJson("/api/rooms/{$this->room->public_id}/seats/{$position}");
    }

    private function leaveSeat(User $user, bool $reserve = true)
    {
        return $this->actingAs($user)->deleteJson("/api/rooms/{$this->room->public_id}/seat".($reserve ? '?reserve=1' : ''));
    }

    private function seat(int $position): RoomSeat
    {
        return RoomSeat::where(['room_id' => $this->room->id, 'position' => $position])->firstOrFail();
    }

    public function test_a_moderator_keeps_the_seat_and_only_they_can_return(): void
    {
        $this->sit($this->moderator, 1)->assertOk();
        $this->leaveSeat($this->moderator)->assertOk()
            ->assertJsonFragment(['reserved_for' => ['id' => $this->moderator->public_id, 'name' => $this->moderator->name]]);
        $this->sit($this->guest, 1)->assertForbidden();
        $this->sit($this->moderator, 1)->assertOk();
        $this->assertFalse($this->seat(1)->is_locked);
        $this->assertNull($this->seat(1)->reserved_for_user_id);
    }

    public function test_leaving_without_reserving_opens_the_seat_and_members_cannot_reserve(): void
    {
        $this->sit($this->moderator, 1)->assertOk();
        $this->leaveSeat($this->moderator, false)->assertOk();
        $this->sit($this->guest, 1)->assertOk();
        $this->leaveSeat($this->guest)->assertForbidden();
        $this->assertSame($this->guest->id, $this->seat(1)->user_id);
    }

    public function test_reservation_ends_when_sitting_elsewhere_unlocking_or_losing_the_role(): void
    {
        $url = "/api/rooms/{$this->room->public_id}";
        $reserve = function () {
            $this->sit($this->moderator, 1)->assertOk();
            $this->leaveSeat($this->moderator)->assertOk();
            $this->assertTrue($this->seat(1)->is_locked);
        };
        $released = function () {
            $this->assertFalse($this->seat(1)->is_locked);
            $this->assertNull($this->seat(1)->reserved_for_user_id);
        };

        $reserve();
        $this->sit($this->moderator, 2)->assertOk();
        $released();

        $reserve();
        $this->actingAs($this->host)->patchJson("$url/seats/1/lock", ['locked' => false])->assertOk();
        $released();

        $reserve();
        $this->actingAs($this->host)->patchJson("$url/moderators/{$this->moderator->public_id}", ['moderator' => false])->assertOk();
        $released();
    }
}
