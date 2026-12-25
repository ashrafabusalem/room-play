<?php

namespace Tests\Feature;

use App\Models\BoardGameSession;
use App\Models\FriendRequest;
use App\Models\Room;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AchievementAndRoomLinkTest extends TestCase
{
    use RefreshDatabase;

    public function test_achievements_are_earned_from_server_activity_and_stay_earned(): void
    {
        $me = User::factory()->create();
        $friend = User::factory()->create();

        $this->getJson('/api/achievements')->assertUnauthorized();
        $this->actingAs($me)->getJson('/api/achievements')
            ->assertOk()->assertJsonPath('achievements.0.progress', 0)
            ->assertJsonPath('achievements.0.earned_at', null);

        $room = Room::create(['host_user_id' => $me->id, 'name' => 'Test Room']);
        $friendship = FriendRequest::create([
            'requester_id' => $me->id,
            'addressee_id' => $friend->id,
            'status' => 'accepted',
        ]);
        BoardGameSession::create([
            'room_id' => $room->id,
            'host_user_id' => $me->id,
            'game' => 'ludo',
            'status' => 'finished',
            'players' => [$me->id, $friend->id],
            'played_user_ids' => [$me->id],
            'state' => [],
        ]);

        $response = $this->actingAs($me)->getJson('/api/achievements')->assertOk();
        $items = collect($response->json('achievements'))->keyBy('key');
        foreach (['first_game', 'first_room', 'first_friend'] as $key) {
            $this->assertSame(1, $items[$key]['progress']);
            $this->assertNotNull($items[$key]['earned_at']);
        }
        $this->assertNull($items['five_games']['earned_at']);
        $this->assertDatabaseCount('user_achievements', 3);

        $friendship->delete();
        $response = $this->actingAs($me)->getJson('/api/achievements')->assertOk();
        $items = collect($response->json('achievements'))->keyBy('key');
        $this->assertSame(0, $items['first_friend']['progress']);
        $this->assertNotNull($items['first_friend']['earned_at']);
        $this->assertDatabaseCount('user_achievements', 3);
        $this->actingAs($friend)->getJson('/api/achievements')
            ->assertJsonPath('achievements.0.progress', 0);
    }

    public function test_room_link_only_shows_open_rooms_and_escapes_names(): void
    {
        $host = User::factory()->create();
        $room = Room::create([
            'host_user_id' => $host->id,
            'name' => '<script>alert(1)</script>',
        ]);
        $this->get("/r/{$room->public_id}")
            ->assertOk()
            ->assertSee('roomplay://open/r/'.$room->public_id, false)
            ->assertDontSee('<script>', false);
        $this->withHeader('Accept-Language', 'ar')->get("/r/{$room->public_id}")
            ->assertOk()->assertSee('dir="rtl"', false);
        $room->update(['closed_at' => now()]);
        $this->get("/r/{$room->public_id}")->assertNotFound();
        $this->get('/r/123')->assertNotFound();
    }
}
