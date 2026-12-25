<?php

namespace Tests\Feature;

use App\Events\RoomStateChanged;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\RoomGroupMember;
use App\Models\RoomSeat;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Tests\TestCase;

class RoomSeatCountTest extends TestCase
{
    use RefreshDatabase;

    public function test_creation_supports_each_layout_and_defaults_to_ten(): void
    {
        foreach ([null, ...Room::SEAT_COUNTS] as $count) {
            $host = User::factory()->create();
            $response = $this->actingAs($host, 'sanctum')->postJson('/api/rooms', [
                'name' => 'My room', 'language' => 'EN',
                ...($count === null ? [] : ['seat_count' => $count]),
            ])->assertCreated()->assertJsonPath('room.seat_count', $count ?? 10)
                ->assertJsonCount($count ?? 10, 'room.seats');
            $this->assertSame(range(1, $count ?? 10), array_column($response->json('room.seats'), 'position'));
            $this->assertEmpty(array_filter(array_column($response->json('room.seats'), 'user')));
        }
    }

    public function test_shrink_and_grow_preserve_memberships_remaining_occupants_and_locks(): void
    {
        Event::fake([RoomStateChanged::class]);
        [$room, $host] = $this->createRoom();
        $guest = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $guest->id]);
        RoomGroupMember::create(['room_id' => $room->id, 'user_id' => $guest->id]);
        RoomSeat::where('room_id', $room->id)->where('position', 2)->update(['user_id' => $host->id, 'mic_muted' => false]);
        RoomSeat::where('room_id', $room->id)->where('position', 3)->update(['is_locked' => true]);
        RoomSeat::where('room_id', $room->id)->where('position', 10)->update(['user_id' => $guest->id, 'mic_muted' => false]);
        $url = "/api/rooms/{$room->public_id}/settings";
        $data = ['name' => 'My room', 'language' => 'EN', 'tag' => 'chatting', 'is_locked' => false];

        $shrink = $this->patchJson($url, [...$data, 'seat_count' => 4])->assertOk()
            ->assertJsonCount(4, 'room.seats')->assertJsonPath('room.seat_count', 4)
            ->assertJsonPath('room.seats.1.user.id', $host->public_id)
            ->assertJsonPath('room.seats.1.mic_muted', false)
            ->assertJsonPath('room.seats.2.is_locked', true)
            ->assertJsonPath('room.member_count', 2)->assertJsonPath('room.group_member_count', 2);
        $this->assertDatabaseHas('room_members', ['room_id' => $room->id, 'user_id' => $guest->id]);
        $this->assertDatabaseHas('room_group_memberships', ['room_id' => $room->id, 'user_id' => $guest->id]);
        $this->assertSame(0, RoomSeat::where('room_id', $room->id)->where('user_id', $guest->id)->count());
        $this->assertSame(4, $room->fresh()->seat_count);
        Event::assertDispatched(RoomStateChanged::class, fn ($event) => $event->room->seats->count() === 4);

        // The displaced member stays in the audience and can take a valid seat.
        $this->actingAs($guest, 'sanctum')->putJson("/api/rooms/{$room->public_id}/seats/10")->assertNotFound();
        $this->putJson("/api/rooms/{$room->public_id}/seats/4")->assertOk();
        $grow = $this->actingAs($host, 'sanctum')->patchJson($url, [...$data, 'seat_count' => 8])->assertOk()
            ->assertJsonCount(8, 'room.seats')->assertJsonPath('room.seat_count', 8)
            ->assertJsonPath('room.seats.3.user.id', $guest->public_id)
            ->assertJsonPath('room.seats.2.is_locked', true);
        $this->assertGreaterThan($shrink->json('room.state_version'), $grow->json('room.state_version'));
        foreach (array_slice($grow->json('room.seats'), 4) as $seat) {
            $this->assertNull($seat['user']);
            $this->assertFalse($seat['is_locked']);
            $this->assertTrue($seat['mic_muted']);
        }
        // Repeating the setting is idempotent; old clients can omit seat_count.
        $this->patchJson($url, [...$data, 'seat_count' => 8])->assertOk()->assertJsonCount(8, 'room.seats');
        $this->patchJson($url, $data)->assertOk()->assertJsonCount(8, 'room.seats');
        $this->getJson("/api/rooms/{$room->public_id}")->assertOk()->assertJsonCount(8, 'data.seats');
    }

    public function test_only_owner_can_resize_and_closed_rooms_cannot_change(): void
    {
        [$room, $host] = $this->createRoom();
        $data = ['name' => 'My room', 'language' => 'EN', 'tag' => 'chatting', 'is_locked' => false, 'seat_count' => 4];
        $url = "/api/rooms/{$room->public_id}/settings";
        foreach (['member', 'moderator', null] as $role) {
            $user = User::factory()->create();
            if ($role) RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id, 'role' => $role]);
            $this->actingAs($user, 'sanctum')->patchJson($url, $data)->assertForbidden();
        }
        $this->assertSame(10, $room->fresh()->seat_count);
        $room->update(['closed_at' => now()]);
        $this->actingAs($host, 'sanctum')->patchJson($url, $data)->assertNotFound();
    }

    public function test_invalid_counts_are_rejected_without_changing_the_room(): void
    {
        [$room] = $this->createRoom();
        foreach ([0, -1, 5, 100, 4.5, 'invalid', null] as $count) {
            $this->patchJson("/api/rooms/{$room->public_id}/settings", [
                'name' => 'My room', 'language' => 'EN', 'tag' => 'chatting', 'is_locked' => false, 'seat_count' => $count,
            ])->assertUnprocessable()->assertJsonValidationErrors('seat_count');
        }
        $this->assertSame(10, $room->fresh()->seat_count);
        $this->assertSame(10, $room->seats()->count());
        $this->actingAs(User::factory()->create(), 'sanctum')->postJson('/api/rooms', [
            'name' => 'New room', 'language' => 'EN', 'seat_count' => 5,
        ])->assertUnprocessable()->assertJsonValidationErrors('seat_count');
    }

    private function createRoom(): array
    {
        $host = User::factory()->create();
        $response = $this->actingAs($host, 'sanctum')->postJson('/api/rooms', [
            'name' => 'My room', 'language' => 'EN',
        ])->assertCreated();
        return [Room::where('public_id', $response->json('room.id'))->firstOrFail(), $host];
    }
}
