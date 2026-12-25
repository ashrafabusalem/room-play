<?php

namespace App\Services;

use App\Models\BoardGameSession;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final class DailyMissions
{
    // A single UTC reset prevents changing device time or timezone to farm Gold.
    public function day(): CarbonImmutable { return CarbonImmutable::now('UTC')->startOfDay(); }

    public function games(User $user): int
    {
        $start = $this->day();
        return BoardGameSession::where('status', 'finished')
            ->whereBetween('updated_at', [$start, $start->addDay()->subMicrosecond()])
            ->whereJsonContains('played_user_ids', $user->id)->get()
            ->filter(fn ($s) => $s->started_at && count(array_unique($s->players ?? [])) >= 2
                && $s->started_at->diffInSeconds($s->updated_at) >= max(30, (int)($s->reward_policy['game_reward_min_seconds'] ?? 30)))
            ->count();
    }

    public function progress(User $user, string $key): int
    {
        return $key === 'check_in' ? 1 : $this->games($user);
    }

    public function summary(User $user): array
    {
        $day = $this->day();
        $claimed = DB::table('daily_mission_claims')->where('user_id', $user->id)
            ->where('day', $day->toDateString())->pluck('gold', 'mission_key');
        $days = DB::table('daily_mission_claims')->where('user_id', $user->id)
            ->where('mission_key', 'check_in')->orderByDesc('day')->pluck('day')->flip();
        $cursor = $days->has($day->toDateString()) ? $day : $day->subDay();
        $streak = 0;
        while ($days->has($cursor->toDateString())) { $streak++; $cursor = $cursor->subDay(); }
        $games = $this->games($user);
        return [
            'day'=>$day->toDateString(), 'resets_at'=>$day->addDay()->toISOString(), 'streak'=>$streak,
            'balance'=>(int)($user->wallet()->value('balance') ?? 0),
            'missions'=>DB::table('daily_mission_definitions')->where('enabled', true)->orderBy('target')->orderBy('key')->get()
                ->map(fn ($m) => ['key'=>$m->key, 'target'=>(int)$m->target, 'gold'=>(int)($claimed[$m->key] ?? $m->gold),
                    'progress'=>min((int)$m->target, $m->key === 'check_in' ? 1 : $games),
                    'claimed'=>$claimed->has($m->key)])->values()->all(),
        ];
    }
}
