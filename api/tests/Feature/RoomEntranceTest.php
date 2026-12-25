<?php

namespace Tests\Feature;

use App\Events\RoomStateChanged;
use App\Models\Room;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomEntranceTest extends TestCase
{
    use RefreshDatabase;

    public function test_each_entrance_is_shared_across_accounts_and_transports(): void
    {
        $owner = User::factory()->create();
        $guest = User::factory()->create();
        $room = Room::create(['host_user_id' => $owner->id, 'name' => 'Stage']);
        $url = '/api/rooms/'.$room->public_id;
        $this->actingAs($owner, 'sanctum')->postJson($url.'/join', ['entrance_style' => 'pulse'])->assertOk();
        $this->actingAs($guest, 'sanctum')->postJson($url.'/join', ['entrance_style' => 'royal'])->assertOk();
        $members = collect($this->actingAs($owner, 'sanctum')->getJson($url)->assertOk()->json('data.members'))->keyBy('id');
        $arrival = $members[$guest->public_id];
        $this->assertSame('pulse', $members[$owner->public_id]['entrance_style']);
        $this->assertSame('royal', $arrival['entrance_style']);
        $this->assertNotEmpty($arrival['entrance_id']);
        $broadcast = (new RoomStateChanged($room->fresh()))->broadcastWith();
        $other = collect($broadcast['room']['members'])->firstWhere('id', $guest->public_id);
        $this->assertSame($arrival['entrance_id'], $other['entrance_id']);
        $this->assertSame('royal', $other['entrance_style']);
        $this->assertArrayNotHasKey('coins', $other);
        $this->actingAs($guest, 'sanctum')->postJson($url.'/join', ['as_audience' => false, 'entrance_style' => 'nova'])
            ->assertOk()->assertJsonFragment(['entrance_id' => $arrival['entrance_id'], 'entrance_style' => 'royal']);
        $this->deleteJson($url.'/leave')->assertOk();
        $this->postJson($url.'/join', ['entrance_style' => 'off'])->assertOk()
            ->assertJsonMissing(['entrance_id' => $arrival['entrance_id']])->assertJsonFragment(['entrance_style' => 'off']);
        $this->travel(91)->seconds();
        $this->postJson($url.'/join', ['entrance_style' => 'pulse'])->assertOk()->assertJsonMissing(['entrance_style' => 'off']);
    }

    public function test_legacy_defaults_and_invalid_styles(): void
    {
        $host = User::factory()->create();
        $room = Room::create(['host_user_id' => $host->id, 'name' => 'Stage']);
        $url = '/api/rooms/'.$room->public_id.'/join';
        $this->actingAs($host, 'sanctum')->postJson($url, ['entrance_style' => 'unknown'])->assertUnprocessable();
        $this->assertDatabaseCount('room_members', 0);
        $this->postJson($url)->assertOk()->assertJsonPath('room.members.0.entrance_style', 'nova');
    }
}
