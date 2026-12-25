<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BoardGameSession;
use App\Models\FriendRequest;
use App\Models\Room;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AchievementController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $progress = [
            'games' => BoardGameSession::where('status', 'finished')
                ->whereJsonContains('played_user_ids', $userId)->count(),
            'rooms' => Room::where('host_user_id', $userId)->count(),
            'friends' => FriendRequest::where('status', 'accepted')
                ->where(fn ($query) => $query->where('requester_id', $userId)
                    ->orWhere('addressee_id', $userId))->count(),
        ];
        $goals = [
            ['key' => 'first_game', 'metric' => 'games', 'target' => 1],
            ['key' => 'five_games', 'metric' => 'games', 'target' => 5],
            ['key' => 'first_room', 'metric' => 'rooms', 'target' => 1],
            ['key' => 'three_rooms', 'metric' => 'rooms', 'target' => 3],
            ['key' => 'first_friend', 'metric' => 'friends', 'target' => 1],
            ['key' => 'five_friends', 'metric' => 'friends', 'target' => 5],
        ];

        // Backfill past activity when achievements are viewed. insertOrIgnore
        // preserves the original earned date and keeps badges after friends leave.
        foreach ($goals as $goal) {
            if ($progress[$goal['metric']] >= $goal['target']) {
                DB::table('user_achievements')->insertOrIgnore([
                    'user_id' => $userId,
                    'achievement_key' => $goal['key'],
                    'earned_at' => now(),
                ]);
            }
        }
        $earned = DB::table('user_achievements')->where('user_id', $userId)
            ->pluck('earned_at', 'achievement_key');

        return response()->json(['achievements' => array_map(fn ($goal) => [
            'key' => $goal['key'],
            'progress' => min($progress[$goal['metric']], $goal['target']),
            'target' => $goal['target'],
            'earned_at' => $earned[$goal['key']] ?? null,
        ], $goals)]);
    }
}
