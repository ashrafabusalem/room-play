<?php

namespace Tests\Feature;

use App\Models\BoardGameSession;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\User;
use App\Services\LudoGame;
use App\Services\PoolSimulation;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BoardGameTest extends TestCase
{
    use RefreshDatabase;

    public function test_cards_never_expose_other_hands_or_draw_pile(): void
    {
        [$room, $users, $session] = $this->active('cards');
        $this->assertSame([], $session['state']['hand']);
        $this->assertArrayNotHasKey('hands', $session['state']);
        $this->assertArrayNotHasKey('deck', $session['state']);
        $this->assertArrayNotHasKey('discard', $session['state']);
        $url = "/api/rooms/{$room->public_id}/board-games/cards";
        $first = $this->actingAs($users[1], 'sanctum')->getJson($url)->assertOk()->json('session');
        $second = $this->actingAs($users[2], 'sanctum')->getJson($url)->assertOk()->json('session');
        $this->assertCount(7, $first['state']['hand']);
        $this->assertCount(7, $second['state']['hand']);
        $this->assertSame([], array_intersect(array_column($first['state']['hand'], 'id'), array_column($second['state']['hand'], 'id')));
        $this->command($users[2], $second, 'action', ['action' => 'draw'])->assertForbidden();
        $this->command($users[1], $first, 'action', ['action' => 'play', 'card' => $second['state']['hand'][0]['id']])->assertConflict();
        $next = $this->command($users[1], $first, 'action', ['action' => 'draw'])->assertOk()->json('session');
        $this->assertArrayNotHasKey('deck', $next['state']);
        $this->command($users[1], $first, 'action', ['action' => 'draw'])->assertConflict();
    }

    private function room(): array
    {
        $users = User::factory()->count(6)->create();
        $room = Room::create(['name' => 'Board games', 'host_user_id' => $users[0]->id]);
        foreach ($users->take(5) as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        }

        return [$room, $users];
    }

    private function lobby(Room $room, User $host, string $game): array
    {
        return $this->actingAs($host, 'sanctum')->postJson("/api/rooms/{$room->public_id}/board-games/{$game}")
            ->assertCreated()->json('session');
    }

    private function command(User $user, array $session, string $action, array $data = [])
    {
        return $this->actingAs($user, 'sanctum')->postJson("/api/board-game-sessions/{$session['id']}/{$action}", ['version' => $session['version']] + $data);
    }

    private function active(string $game): array
    {
        [$room, $users] = $this->room();
        $session = $this->lobby($room, $users[0], $game);
        foreach (($game === 'pool' ? [1, 2, 3, 4] : [1, 2]) as $i) {
            $session = $this->command($users[$i], $session, 'join')->assertOk()->json('session');
        }
        $session = $this->command($users[0], $session, 'start')->assertOk()->assertJsonPath('session.is_player', false)->json('session');

        return [$room, $users, $session];
    }

    public function test_opt_in_public_identity_host_spectating_and_fresh_session(): void
    {
        [$room, $users, $session] = $this->active('pool');
        $this->assertSame((string) $users[1]->public_id, $session['players'][0]['id']);
        $this->assertNull($session['my_index']);
        $this->assertSame([$users[1]->id, $users[2]->id, $users[3]->id, $users[4]->id], BoardGameSession::first()->players);
        $this->assertSame(4, $session['state']['player_count']);
        $this->actingAs($users[0], 'sanctum')->postJson("/api/rooms/{$room->public_id}/board-games/pool")->assertOk()->assertJsonPath('session.id', $session['id']);
        $this->command($users[1], $session, 'finish')->assertForbidden();
        $done = $this->command($users[0], $session, 'finish')->assertOk()->assertJsonPath('session.status', 'finished')->json('session');
        $this->getJson("/api/rooms/{$room->public_id}/board-games/pool")->assertOk()->assertJsonPath('session.id', $done['id']);
        $fresh = $this->lobby($room, $users[0], 'pool');
        $this->assertNotSame($done['id'], $fresh['id']);
    }

    public function test_membership_closed_rooms_capacity_and_start_requirements(): void
    {
        [$room, $users] = $this->room();
        $session = $this->lobby($room, $users[0], 'pool');
        $url = "/api/rooms/{$room->public_id}/board-games/pool";
        $this->actingAs($users[5], 'sanctum')->getJson($url)->assertForbidden();
        $this->postJson($url)->assertForbidden();
        $this->command($users[5], $session, 'join')->assertForbidden();
        $this->command($users[0], $session, 'start')->assertUnprocessable();
        $session = $this->command($users[1], $session, 'join')->assertOk()->json('session');
        $this->command($users[1], $session, 'join')->assertConflict();
        $session = $this->command($users[2], $session, 'join')->assertOk()->json('session');
        $this->command($users[0], $session, 'start')->assertUnprocessable();
        $session = $this->command($users[3], $session, 'join')->assertOk()->json('session');
        $session = $this->command($users[4], $session, 'join')->assertOk()->json('session');
        $this->command($users[0], $session, 'join')->assertConflict();
        $this->command($users[1], $session, 'start')->assertForbidden();
        RoomMember::where('room_id', $room->id)->where('user_id', $users[2]->id)->delete();
        $this->command($users[0], $session, 'start')->assertConflict();
        $this->command($users[2], $session, 'finish')->assertForbidden();
        $room->update(['closed_at' => now()]);
        $this->actingAs($users[0], 'sanctum')->getJson($url)->assertConflict();
        $this->postJson($url)->assertConflict();
        $this->command($users[0], $session, 'finish')->assertConflict();
    }

    public function test_pool_singles_requires_two_players_and_preserves_selected_format(): void
    {
        [$room, $users] = $this->room();
        $url = "/api/rooms/{$room->public_id}/board-games/pool";
        $this->actingAs($users[0], 'sanctum')->postJson($url, ['player_count' => 3])->assertUnprocessable();
        $session = $this->postJson($url, ['player_count' => 2])->assertCreated()
            ->assertJsonPath('session.state.lobby_player_count', 2)->json('session');
        $this->command($users[0], $session, 'start')->assertUnprocessable();
        $session = $this->command($users[1], $session, 'join')->assertOk()->json('session');
        $this->command($users[0], $session, 'start')->assertUnprocessable();
        $session = $this->command($users[2], $session, 'join')->assertOk()->json('session');
        $this->command($users[3], $session, 'join')->assertConflict();
        $this->actingAs($users[0], 'sanctum')->postJson($url, ['player_count' => 4])->assertOk()
            ->assertJsonPath('session.state.lobby_player_count', 2);
        $session = $this->command($users[0], $session, 'start')->assertOk()
            ->assertJsonPath('session.state.player_count', 2)->json('session');
        $this->assertCount(2, $session['players']);
        $shot = $this->command($users[1], $session, 'action', ['action' => 'shoot', 'angle' => 0, 'power' => 0])
            ->assertOk()->json('session');
        $this->assertSame(1, $shot['state']['player']);
    }

    public function test_pool_authoritative_shot_replay_and_duplicate_protection(): void
    {
        [$room, $users, $session] = $this->active('pool');
        $shot = ['action' => 'shoot', 'angle' => 0, 'power' => 0, 'spin_x' => .2, 'spin_y' => -.3, 'balls' => [], 'winner' => 0];
        $this->command($users[0], $session, 'action', $shot)->assertForbidden();
        $this->command($users[2], $session, 'action', $shot)->assertForbidden();
        $this->command($users[1], $session, 'action', ['action' => 'place', 'x' => 100, 'y' => 100])->assertConflict();
        $result = $this->command($users[1], $session, 'action', $shot)->assertOk()
            ->assertJsonPath('session.state.foul', 'noContact')->assertJsonPath('session.state.player', 1)
            ->assertJsonPath('session.state.last_shot_version', $session['version'] + 1)->json('session');
        $this->assertCount(16, $result['state']['balls']);
        $this->assertEquals($session['state'], $result['state']['last_shot']['before']);
        $this->assertEquals(.2, $result['state']['last_shot']['spin_x']);
        $this->assertEquals(-.3, $result['state']['last_shot']['spin_y']);
        $this->assertNull($result['state']['winner']);
        $this->command($users[1], $session, 'action', $shot)->assertConflict();
        $this->command($users[2], $result, 'action', $shot)->assertConflict();
        $this->command($users[2], $result, 'action', ['action' => 'place', 'x' => 700, 'y' => 250])->assertUnprocessable();
        $result = $this->command($users[2], $result, 'action', ['action' => 'place', 'x' => 200, 'y' => 200])->assertOk()->json('session');
        $this->assertFalse($result['state']['ball_in_hand']);
        $this->command($users[2], $result, 'action', ['action' => 'shoot', 'angle' => 'NaN', 'power' => 1])->assertUnprocessable();
    }

    public function test_ludo_roll_cannot_be_supplied_by_client_and_stale_roll_does_not_mutate(): void
    {
        [, $users, $session] = $this->active('ludo');
        $result = $this->command($users[1], $session, 'action', ['action' => 'roll', 'dice' => 99])->assertOk()->json('session');
        $this->assertGreaterThanOrEqual(1, $result['state']['last_roll']);
        $this->assertLessThanOrEqual(6, $result['state']['last_roll']);
        $this->command($users[1], $session, 'action', ['action' => 'roll'])->assertConflict();
        $this->assertSame($result['version'], BoardGameSession::first()->version);
    }

    public function test_ludo_four_player_limit_and_missing_version(): void
    {
        [$room, $users] = $this->room();
        $session = $this->lobby($room, $users[0], 'ludo');
        $this->postJson("/api/board-game-sessions/{$session['id']}/join")->assertUnprocessable();
        foreach ([1, 2, 3, 4] as $i) {
            $session = $this->command($users[$i], $session, 'join')->assertOk()->json('session');
        }
        $this->command($users[0], $session, 'join')->assertConflict();
        $session = $this->command($users[0], $session, 'start')->assertOk()->json('session');
        $this->assertCount(4, $session['state']['tokens']);
        $this->command($users[1], $session, 'action', ['action' => 'move', 'token' => 0])->assertConflict();
    }

    public function test_ludo_spawn_three_sixes_capture_safe_squares_and_exact_finish(): void
    {
        $game = new LudoGame;
        $state = $game->initialState(2);
        $state = $game->move($game->resolveRoll($state, 6), 0);
        $this->assertSame(0, $state['tokens'][0][0]);
        $state = $game->move($game->resolveRoll($state, 6), 0);
        $state = $game->resolveRoll($state, 6);
        $this->assertSame(1, $state['turn']);
        $this->assertSame(6, $state['tokens'][0][0]);
        $this->assertNull($state['dice']);
        $state = $game->initialState(2);
        $state['tokens'] = [[12, -1, -1, -1], [1, 1, -1, -1]];
        $state = $game->move($game->resolveRoll($state, 2), 0);
        $this->assertSame([-1, -1, -1, -1], $state['tokens'][1]);
        $this->assertSame(0, $state['turn']);
        $state = $game->initialState(2);
        $state['tokens'] = [[12, -1, -1, -1], [0, -1, -1, -1]];
        $state = $game->move($game->resolveRoll($state, 1), 0);
        $this->assertSame(0, $state['tokens'][1][0]);
        $this->assertSame(1, $state['turn']);
        $state = $game->initialState(2);
        $state['tokens'][0] = [56, 57, 57, 57];
        $overshoot = $game->resolveRoll($state, 2);
        $this->assertSame([], $overshoot['legal']);
        $state = $game->move($game->resolveRoll($state, 1), 0);
        $this->assertSame(0, $state['winner']);
        $this->assertSame([57, 57, 57, 57], $state['tokens'][0]);
    }

    public function test_pool_rules_groups_fouls_called_eight_and_break(): void
    {
        $pool = new PoolSimulation;
        $initial = $pool->initialState();
        $state = $pool->resolve($initial, range(1, 15), [], 1, true, 3, null, null);
        $this->assertSame('illegalBreak', $state['foul']);
        $initial['break_shot'] = false;
        $state = $pool->resolve($initial, range(1, 15), [9], 9, false, 0, null, null);
        $this->assertSame('stripes', $state['player_one_group']);
        $this->assertSame(0, $state['player']);
        $this->assertSame('wrongBall', $pool->resolve($state, range(1, 15), [], 1, true, 0, null, null)['foul']);
        $this->assertSame('noRail', $pool->resolve($state, range(1, 15), [], 9, false, 0, null, null)['foul']);
        $this->assertSame('scratch', $pool->resolve($state, [8], [0, 8], 8, false, 0, 2, 2)['foul']);
        $this->assertSame(0, $pool->resolve($state, [8], [8], 8, false, 0, 2, 2)['winner']);
        $this->assertSame(1, $pool->resolve($state, [8], [8], 8, false, 0, 2, 3)['winner']);
        $this->assertSame(1, $pool->resolve($state, [8, 9], [8, 9], 9, false, 0, 2, 2)['winner']);
    }

    public function test_pool_doubles_share_groups_rotate_teammates_and_win_as_a_team(): void
    {
        $pool = new PoolSimulation;
        $state = $pool->initialState(4);
        $this->assertSame(4, $state['player_count']);
        $state['break_shot'] = false;
        $state = $pool->resolve($state, range(1, 15), [1], 1, true, 0, null, null);
        $this->assertSame('solids', $state['player_one_group']);
        $this->assertSame(2, $state['player']); // Team 1's other player.
        $state = $pool->resolve($state, range(1, 15), [], 1, true, 0, null, null);
        $this->assertSame(3, $state['player']); // Team 2.
        $state = $pool->resolve($state, range(1, 15), [9], 9, true, 0, null, null);
        $this->assertSame(1, $state['player']); // Team 2's other player.
        $state = $pool->resolve($state, range(1, 15), [], 1, true, 0, null, null);
        $this->assertSame('wrongBall', $state['foul']);
        $this->assertSame(2, $state['player']); // Ball in hand for Team 1.
        $this->assertTrue($state['ball_in_hand']);

        $state['player'] = 3;
        $this->assertSame(1, $pool->resolve($state, [8], [8], 8, false, 0, 2, 2)['winner']);
        $state['player'] = 2;
        $this->assertSame(1, $pool->resolve($state, [8, 1], [8], 8, false, 0, 2, 2)['winner']);
    }

    public function test_pool_physics_is_deterministic_and_outputs_finite_balls(): void
    {
        $pool = new PoolSimulation;
        $state = $pool->initialState();
        $shot = $pool->shoot($state, 0, 1, .5, -.5);
        $this->assertSame($shot, $pool->shoot($state, 0, 1, .5, -.5));
        $this->assertNotEquals($state['balls'], $shot['balls']);
        foreach ($shot['balls'] as $ball) {
            $this->assertTrue(is_finite((float) $ball['x']) && is_finite((float) $ball['y']));
            $this->assertArrayNotHasKey('vx', $ball);
        }
    }

    public function test_ludo_winning_move_finishes_session_and_departed_player_cannot_act(): void
    {
        [$room, $users, $session] = $this->active('ludo');
        $state = $session['state'];
        $state['tokens'][0] = [56, 57, 57, 57];
        $state = (new LudoGame)->resolveRoll($state, 1);
        BoardGameSession::first()->update(['state' => $state, 'started_at' => now()->subMinutes(2), 'played_user_ids' => [$users[2]->id]]);
        $done = $this->command($users[1], $session, 'action', ['action' => 'move', 'token' => 0])
            ->assertOk()->assertJsonPath('session.status', 'finished')->assertJsonPath('session.state.winner', 0)->json('session');
        $this->assertSame(50, $done['reward']['gold']);
        $this->assertDatabaseCount('game_rewards', 2);
        $this->command($users[1], $done, 'action', ['action' => 'roll'])->assertConflict();
        RoomMember::where('room_id', $room->id)->where('user_id', $users[1]->id)->delete();
        $this->command($users[1], $done, 'action', ['action' => 'roll'])->assertForbidden();
        $this->getJson("/api/rooms/{$room->public_id}/board-games/ludo")->assertForbidden();
    }

    public function test_pool_eight_is_respotted_on_break_and_loses_when_potted_early(): void
    {
        $pool = new PoolSimulation;
        $state = $pool->initialState();
        foreach ($state['balls'] as &$ball) {
            $ball['pocketed'] = $ball['number'] !== 0 && $ball['number'] !== 8;
            if ($ball['number'] === 0) {
                $ball['x'] = 500;
                $ball['y'] = 100;
            }
            if ($ball['number'] === 8) {
                $ball['x'] = 500;
                $ball['y'] = 42;
            }
        }
        unset($ball);
        $shot = $pool->shoot($state, -M_PI / 2, .2);
        $eight = array_values(array_filter($shot['balls'], fn ($b) => $b['number'] === 8))[0];
        $this->assertFalse($eight['pocketed']);
        $this->assertEquals(700, $eight['x']);
        $this->assertEquals(250, $eight['y']);
        $this->assertNull($shot['winner']);
        $state['break_shot'] = false;
        $shot = $pool->shoot($state, -M_PI / 2, .2);
        $this->assertSame(1, $shot['winner']);
        $this->assertSame('wrongBall', $shot['foul']);
    }
}
