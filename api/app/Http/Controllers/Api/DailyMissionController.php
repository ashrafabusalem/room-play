<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\{CoinLedger, DailyMissions};
use Illuminate\Http\{Request, JsonResponse};
use Illuminate\Support\Facades\DB;

class DailyMissionController extends Controller
{
    public function index(Request $request, DailyMissions $missions): JsonResponse
    {
        return response()->json($missions->summary($request->user()));
    }

    public function claim(Request $request, string $key, DailyMissions $missions): JsonResponse
    {
        $awardedGold = DB::transaction(function () use ($request, $key, $missions) {
            $user = User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
            $definition = DB::table('daily_mission_definitions')->where('key', $key)->where('enabled', true)->first();
            abort_unless($definition, 404);
            $day = $missions->day()->toDateString();
            if (DB::table('daily_mission_claims')->where(['user_id'=>$user->id, 'mission_key'=>$key, 'day'=>$day])->exists()) return 0;
            abort_unless($missions->progress($user, $key) >= $definition->target, 422, 'Mission not completed.');
            DB::table('daily_mission_claims')->insert(['user_id'=>$user->id, 'mission_key'=>$key, 'day'=>$day, 'gold'=>$definition->gold, 'created_at'=>now()]);
            if ($definition->gold > 0) app(CoinLedger::class)->post($user, (int)$definition->gold, 'daily_mission', 'Daily mission reward', metadata: ['mission'=>$key, 'day'=>$day]);
            return (int) $definition->gold;
        }, 3);
        return response()->json([...$missions->summary($request->user()), 'awarded_gold' => $awardedGold]);
    }
}
