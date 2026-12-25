<?php

namespace Tests\Feature;

use App\Models\BoardGameSession;
use App\Models\GamePrompt;
use App\Models\GameSession;
use App\Models\GameSessionPlayer;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomActiveGamesTest extends TestCase
{
    use RefreshDatabase;

    public function test_room_members_can_discover_lobbies_and_live_games_without_leaking_secrets(): void
    {
        $host = User::factory()->create();
        $player = User::factory()->create();
        $viewer = User::factory()->create();
        $outsider = User::factory()->create();
        $room = Room::create(['name' => 'Game room', 'host_user_id' => $host->id]);
        foreach ([$host, $player, $viewer] as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        }
        $pool = BoardGameSession::create([
            'room_id' => $room->id, 'host_user_id' => $host->id,
            'game' => 'pool', 'players' => [$player->id],
            'state' => ['lobby_player_count' => 2],
        ]);
        BoardGameSession::create([
            'room_id' => $room->id, 'host_user_id' => $host->id,
            'game' => 'cards', 'status' => 'active', 'players' => [$player->id],
            'state' => ['secret_hand' => ['private']],
        ]);
        $word = GamePrompt::create([
            'game' => 'spy', 'type' => 'word', 'text_en' => 'Museum',
            'text_ar' => 'متحف', 'is_active' => true,
        ]);
        $spy = GameSession::create([
            'room_id' => $room->id, 'host_user_id' => $host->id,
            'game' => 'spy', 'status' => 'active',
            'current_player_id' => $player->id, 'current_prompt_id' => $word->id,
        ]);
        GameSessionPlayer::create([
            'game_session_id' => $spy->id, 'user_id' => $player->id, 'position' => 1,
        ]);
        $url = "/api/rooms/{$room->public_id}/active-games";

        $this->actingAs($outsider, 'sanctum')->getJson($url)->assertForbidden();
        $games = $this->actingAs($viewer, 'sanctum')->getJson($url)->assertOk()->json('games');
        $this->assertCount(3, $games);
        $this->assertSame(['cards', 'spy', 'pool'], array_column($games, 'game'));
        $this->assertTrue($games[2]['can_join']);
        $this->assertSame(2, $games[2]['capacity']);
        $this->assertSame($pool->public_id, $games[2]['session_id']);
        $this->assertFalse($games[1]['can_join']);
        $this->assertStringNotContainsString('Museum', json_encode($games));
        $this->assertStringNotContainsString('secret_hand', json_encode($games));

        $spyState = $this->getJson("/api/rooms/{$room->public_id}/games/spy")
            ->assertOk()->json('session');
        $this->assertNull($spyState['is_spy']);
        $this->assertNull($spyState['word']);
        $this->actingAs($host, 'sanctum')->postJson("/api/spy-game-sessions/{$spy->public_id}/reveal")
            ->assertOk();
        $this->actingAs($viewer, 'sanctum')
            ->getJson("/api/rooms/{$room->public_id}/games/spy")
            ->assertOk()->assertJsonPath('session.word', 'Museum');

        $pool->update(['players' => [$player->id, $host->id]]);
        $full = $this->getJson($url)->assertOk()->json('games');
        $this->assertCount(2, $full);
        $this->assertFalse($full[1]['can_join']);
        $room->update(['closed_at' => now()]);
        $this->getJson($url)->assertConflict();
    }
}
