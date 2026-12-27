<?php

namespace Tests\Feature;

use App\Models\Gift;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\User;
use App\Services\CoinLedger;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomLevelTest extends TestCase
{
    use RefreshDatabase;

    public function test_gifts_raise_the_room_level_once_and_self_gifts_do_not(): void
    {
        $sender = User::factory()->create();
        $friend = User::factory()->create();
        $room = Room::create(['name' => 'Party', 'host_user_id' => $sender->id]);
        foreach ([$sender, $friend] as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        }
        $gift = Gift::create(['name_en' => 'Lion', 'name_ar' => 'أسد', 'emoji' => '🦁', 'price' => 500, 'is_active' => true]);
        app(CoinLedger::class)->post($sender, 2000, 'test', 'Test credit');
        $send = fn (User $to, string $id) => $this->actingAs($sender)->postJson(
            "/api/rooms/{$room->public_id}/gifts/{$gift->id}",
            ['recipient_id' => $to->public_id, 'request_id' => $id],
        );

        $this->assertSame(1, $room->fresh()->levelPayload()['number']);
        $send($sender, 'self')->assertCreated();
        $this->assertSame(0, $room->fresh()->gift_gold);

        $send($friend, 'one')->assertCreated();
        $send($friend, 'one')->assertOk();
        $this->assertSame(['number' => 2, 'gold' => 500, 'from' => 500, 'next' => 2000], $room->fresh()->levelPayload());

        $this->actingAs($sender)->getJson("/api/rooms/{$room->public_id}")
            ->assertOk()->assertJsonPath('data.level.number', 2);
    }

    public function test_level_thresholds(): void
    {
        foreach ([0 => 1, 499 => 1, 500 => 2, 1999 => 2, 2000 => 3, 4500 => 4, 99999999 => 100] as $gold => $level) {
            $this->assertSame($level, (new Room)->forceFill(['gift_gold' => $gold])->levelPayload()['number']);
        }
    }
}
