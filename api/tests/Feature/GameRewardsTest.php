<?php

namespace Tests\Feature;

use App\Models\{AppSetting, BoardGameSession, CoinWallet, Room, RoomMember, User};
use App\Services\GameRewards;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class GameRewardsTest extends TestCase
{
    use RefreshDatabase;
    private function match(): array
    {
        $users = User::factory()->count(2)->create();
        $room = Room::create(['name'=>'Rewards', 'host_user_id'=>$users[0]->id]);
        foreach ($users as $user) RoomMember::create(['room_id'=>$room->id,'user_id'=>$user->id]);
        $session = BoardGameSession::create(['room_id'=>$room->id,'host_user_id'=>$users[0]->id,'game'=>'ludo','status'=>'finished',
            'players'=>$users->pluck('id')->all(),'played_user_ids'=>$users->pluck('id')->all(), 'state'=>['winner'=>0],
            'started_at'=>now()->subMinutes(2),'reward_policy'=>app(GameRewards::class)->policy()]);
        return [$session,$users];
    }
    private function settle(BoardGameSession $session): void
    {
        DB::transaction(function () use ($session) {
            $locked = BoardGameSession::whereKey($session->id)->lockForUpdate()->firstOrFail();
            app(GameRewards::class)->settle($locked);
            $locked->save();
        });
    }
    public function test_rewards_are_50_and_10_once_with_append_only_ledger(): void
    {
        [$session,$users] = $this->match();
        $this->settle($session); $this->settle($session);
        $this->assertSame(50, CoinWallet::where('user_id',$users[0]->id)->first()->balance);
        $this->assertSame(10, CoinWallet::where('user_id',$users[1]->id)->first()->balance);
        $this->assertDatabaseCount('game_rewards',2);
        $this->assertSame(2, DB::table('coin_transactions')->where('type','game_reward')->count());
    }
    public function test_pool_doubles_rewards_both_teammates_once(): void
    {
        $users = User::factory()->count(4)->create();
        $room = Room::create(['name' => 'Doubles', 'host_user_id' => $users[0]->id]);
        foreach ($users as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        }
        $ids = $users->pluck('id')->all();
        $session = BoardGameSession::create([
            'room_id' => $room->id, 'host_user_id' => $users[0]->id,
            'game' => 'pool', 'status' => 'finished', 'players' => $ids,
            'played_user_ids' => $ids, 'state' => ['player_count' => 4, 'winner' => 0],
            'started_at' => now()->subMinutes(2),
            'reward_policy' => app(GameRewards::class)->policy(),
        ]);
        $this->settle($session);
        $this->settle($session);
        foreach ([0 => 50, 1 => 10, 2 => 50, 3 => 10] as $index => $expected) {
            $this->assertSame($expected, CoinWallet::where('user_id', $users[$index]->id)->first()->balance);
        }
        $this->assertDatabaseCount('game_rewards', 4);
    }
    public function test_aborted_short_and_idle_matches_do_not_pay(): void
    {
        [$session,$users] = $this->match();
        $session->update(['state'=>['winner'=>null]]); $this->settle($session);
        $this->assertDatabaseCount('game_rewards',0);
        $session->update(['state'=>['winner'=>0],'started_at'=>now()]); $this->settle($session);
        $this->assertDatabaseCount('game_rewards',0);
        [$other] = $this->match();
        $other->update(['played_user_ids'=>[]]); $this->settle($other);
        $this->assertDatabaseCount('game_rewards',0);
    }
    public function test_daily_cap_and_server_policy_snapshot(): void
    {
        AppSetting::current()->update(['game_reward_daily_limit'=>1]);
        [$session,$users] = $this->match();
        AppSetting::current()->update(['game_winner_gold'=>999]);
        $this->settle($session);
        $next = $session->replicate(['public_id','reward_result']); $next->save();
        $this->settle($next);
        $this->assertSame(50, CoinWallet::where('user_id',$users[0]->id)->first()->balance);
        $this->assertDatabaseCount('game_rewards',2);
    }
}
