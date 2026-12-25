<?php

namespace Tests\Feature;

use App\Models\{BoardGameSession, Room, User};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class EngagementTest extends TestCase
{
    use RefreshDatabase;

    public function test_check_in_is_account_scoped_and_retry_safe_and_streak_resets_after_gap(): void
    {
        $user = User::factory()->create();
        $this->travelTo(now()->setDate(2026, 11, 6)->setTime(12, 0));
        $this->actingAs($user, 'sanctum')->postJson('/api/daily-missions/check_in/claim')->assertOk()->assertJsonPath('balance', 5)->assertJsonPath('streak', 1)->assertJsonPath('awarded_gold', 5);
        $this->postJson('/api/daily-missions/check_in/claim')->assertOk()->assertJsonPath('balance', 5)->assertJsonPath('awarded_gold', 0);
        $this->assertDatabaseCount('coin_transactions', 1);
        $this->travel(1)->days();
        $this->postJson('/api/daily-missions/check_in/claim')->assertJsonPath('streak', 2)->assertJsonPath('balance', 10);
        $this->travel(2)->days();
        $this->postJson('/api/daily-missions/check_in/claim')->assertJsonPath('streak', 1);
        $this->actingAs(User::factory()->create(), 'sanctum')->getJson('/api/daily-missions')->assertJsonPath('balance', 0)->assertJsonPath('streak', 0);
    }

    public function test_client_cannot_fake_mission_progress_or_reward(): void
    {
        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum')->postJson('/api/daily-missions/play_game/claim', ['progress'=>999, 'gold'=>999999])->assertUnprocessable();
        $this->assertDatabaseCount('coin_transactions', 0);
        $this->postJson('/api/daily-missions/check_in/claim', ['gold'=>999999])->assertJsonPath('balance', 5);
        DB::table('daily_mission_definitions')->where('key', 'play_game')->update(['enabled'=>false]);
        $this->postJson('/api/daily-missions/play_game/claim')->assertNotFound();
    }

    public function test_only_completed_games_with_actual_participation_and_minimum_duration_count(): void
    {
        $me = User::factory()->create(); $other = User::factory()->create();
        $room = Room::create(['name'=>'Room', 'host_user_id'=>$me->id]);
        $values = ['room_id'=>$room->id, 'host_user_id'=>$me->id, 'game'=>'ludo', 'status'=>'finished', 'players'=>[$me->id, $other->id],
            'played_user_ids'=>[$me->id], 'started_at'=>now()->subMinutes(2), 'reward_policy'=>['game_reward_min_seconds'=>30]];
        BoardGameSession::create([...$values, 'status'=>'playing']);
        BoardGameSession::create([...$values, 'played_user_ids'=>[$other->id]]);
        BoardGameSession::create([...$values, 'started_at'=>now()->subSeconds(5)]);
        $this->actingAs($me, 'sanctum')->postJson('/api/daily-missions/play_game/claim')->assertUnprocessable();
        BoardGameSession::create($values);
        $this->postJson('/api/daily-missions/play_game/claim')->assertOk()->assertJsonPath('balance', 10);
        $this->postJson('/api/daily-missions/play_game/claim')->assertOk()->assertJsonPath('balance', 10);
        $this->postJson('/api/daily-missions/play_three/claim')->assertUnprocessable();
    }

    public function test_cosmetics_cannot_be_equipped_until_earned_and_can_be_removed(): void
    {
        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum')->putJson('/api/cosmetics/violet_orbit/equip')->assertUnprocessable();
        $this->postJson('/api/daily-missions/check_in/claim')->assertOk();
        $this->putJson('/api/cosmetics/violet_orbit/equip')->assertOk()->assertJsonPath('equipped', 'violet_orbit');
        $this->assertDatabaseCount('user_cosmetics', 1);
        $this->putJson('/api/cosmetics/violet_orbit/equip')->assertOk();
        $this->assertDatabaseCount('user_cosmetics', 1);
        $this->assertSame('violet', $user->fresh()->avatarFrame());
        DB::table('cosmetics')->where('key', 'violet_orbit')->update(['target'=>100]);
        $this->putJson('/api/cosmetics/violet_orbit/equip')->assertOk();
        $this->deleteJson('/api/cosmetics/equipped')->assertOk()->assertJsonPath('equipped', null);
        $this->assertDatabaseHas('coin_wallets', ['user_id'=>$user->id, 'balance'=>5]);
        DB::table('cosmetics')->where('key', 'violet_orbit')->update(['enabled'=>false]);
        $this->putJson('/api/cosmetics/violet_orbit/equip')->assertNotFound();
    }

    public function test_only_admin_can_change_rewards_and_unlock_conditions_and_changes_are_audited(): void
    {
        $user = User::factory()->create();
        $this->actingAs($user)->get('/admin/engagement')->assertForbidden();
        $admin = User::factory()->create(['is_admin'=>true]);
        $this->actingAs($admin)->get('/admin/engagement')->assertOk()->assertSee('Daily missions');
        $this->put('/admin/engagement/missions/check_in', ['gold'=>7, 'target'=>10, 'enabled'=>1])->assertSessionHasNoErrors();
        $this->assertDatabaseHas('daily_mission_definitions', ['key'=>'check_in', 'gold'=>7, 'target'=>1]);
        $this->assertDatabaseHas('admin_audits', ['action'=>'daily_mission.updated']);
        $this->actingAs($user, 'sanctum')->postJson('/api/daily-missions/check_in/claim')->assertJsonPath('balance', 7);
    }

    public function test_private_realtime_publishing_address_is_not_sent_to_phones(): void
    {
        config(['broadcasting.connections.reverb.options'=>['host'=>'127.0.0.1', 'port'=>8080, 'scheme'=>'http'],
            'broadcasting.connections.reverb.public_options'=>['host'=>'api.roomsplay.com', 'port'=>443, 'scheme'=>'https']]);
        $this->getJson('/api/content')->assertOk()->assertJsonPath('realtime.host', 'api.roomsplay.com')
            ->assertJsonPath('realtime.port', 443)->assertJsonPath('realtime.scheme', 'https');
    }
}
