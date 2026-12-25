<?php

namespace App\Services;

use App\Models\{AppSetting, BoardGameSession, CoinWallet, RoomMember, User};
use Illuminate\Support\Facades\DB;

final class GameRewards
{
    public function policy(): array
    {
        return AppSetting::current()->fresh()->only(['game_winner_gold', 'game_completion_gold', 'game_reward_daily_limit', 'game_reward_min_seconds']);
    }

    // Invoked inside the existing ROOM -> SESSION transaction. All wallets are
    // acquired in user-id order, matching the gift service's lock order.
    public function settle(BoardGameSession $session): void
    {
        if ($session->reward_result !== null || $session->status !== 'finished') return;
        $winner = $session->state['winner'] ?? null;
        $policy = $session->reward_policy;
        if (!is_int($winner) || !isset($session->players[$winner]) || !$session->started_at || !$policy) return;
        $doublesPool = $session->game === 'pool' && count($session->players) === 4
            && ($session->state['player_count'] ?? null) === 4;
        $results = [];
        $longEnough = $session->started_at->diffInSeconds(now()) >= (int)$policy['game_reward_min_seconds'];
        $players = $session->players;
        sort($players, SORT_NUMERIC);
        foreach ($players as $id) {
            $amount = 0;
            $user = User::find($id);
            if (!$user || $user->blocked_at) continue;
            CoinWallet::firstOrCreate(['user_id' => $id]);
            $wallet = CoinWallet::where('user_id', $id)->lockForUpdate()->firstOrFail();
            $count = DB::table('game_rewards')->where('user_id', $id)->where('created_at', '>=', now()->startOfDay())->count();
            $eligible = $longEnough && in_array($id, $session->played_user_ids ?? [], true)
                && RoomMember::where(['room_id'=>$session->room_id, 'user_id'=>$id])->exists()
                && $count < (int)$policy['game_reward_daily_limit'];
            $isWinner = $doublesPool
                ? array_search($id, $session->players, true) % 2 === $winner
                : $id === $session->players[$winner];
            if ($eligible) {
                $amount = (int)$policy[$isWinner ? 'game_winner_gold' : 'game_completion_gold'];
                if ($amount > 0) {
                    DB::table('game_rewards')->insert(['session_id'=>$session->id, 'user_id'=>$id, 'amount'=>$amount, 'created_at'=>now()]);
                    app(CoinLedger::class)->post($user, $amount, 'game_reward', 'Completed game reward', metadata: [
                        'session_id'=>$session->public_id, 'game'=>$session->game, 'winner'=>$isWinner,
                    ]);
                }
            }
            $results[(string)$id] = ['gold'=>$amount];
        }
        $session->reward_result = $results;
    }
}
