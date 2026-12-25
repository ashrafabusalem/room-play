<?php

namespace App\Services;

use App\Models\{BoardGameSession, FriendRequest, User};
use Illuminate\Support\Facades\DB;

final class CosmeticInventory
{
    public function progress(User $user): array
    {
        return [
            'check_ins'=>DB::table('daily_mission_claims')->where('user_id', $user->id)->where('mission_key', 'check_in')->count(),
            'games'=>BoardGameSession::where('status', 'finished')->whereJsonContains('played_user_ids', $user->id)->get()
                ->filter(fn ($s) => $s->started_at && count(array_unique($s->players ?? [])) >= 2
                    && $s->started_at->diffInSeconds($s->updated_at) >= max(30, (int)($s->reward_policy['game_reward_min_seconds'] ?? 30)))->count(),
            'friends'=>FriendRequest::where('status', 'accepted')->where(fn ($q) => $q->where('requester_id', $user->id)->orWhere('addressee_id', $user->id))->count(),
        ];
    }

    public function summary(User $user): array
    {
        $progress = $this->progress($user);
        $owned = DB::table('user_cosmetics')->where('user_id', $user->id)->pluck('cosmetic_key');
        return ['equipped'=>$user->avatar_frame_key, 'items'=>DB::table('cosmetics')->where('enabled', true)->orderBy('target')->orderBy('key')->get()
            ->map(fn ($item) => ['key'=>$item->key, 'name_en'=>$item->name_en, 'name_ar'=>$item->name_ar, 'style'=>$item->style,
                'metric'=>$item->metric, 'target'=>(int)$item->target, 'progress'=>min((int)$item->target, $progress[$item->metric] ?? 0),
                'owned'=>$owned->contains($item->key), 'available'=>$owned->contains($item->key) || ($progress[$item->metric] ?? 0) >= $item->target])->values()->all()];
    }
}
