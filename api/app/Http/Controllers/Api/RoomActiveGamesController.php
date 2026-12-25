<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BoardGameSession;
use App\Models\GameSession;
use App\Models\Room;
use App\Models\RoomMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RoomActiveGamesController extends Controller
{
    public function index(Request $request, Room $room): JsonResponse
    {
        abort_if($room->closed_at !== null, 409);
        abort_unless(RoomMember::where('room_id', $room->id)
            ->where('user_id', $request->user()->id)->exists(), 403);

        $boards = BoardGameSession::where('room_id', $room->id)
            ->whereIn('status', ['lobby', 'active'])
            ->latest('id')->get()->unique('game')->map(function (BoardGameSession $session) use ($request) {
                $players = $session->players ?? [];
                $capacity = $session->game === 'pool'
                    ? (int) ($session->state['lobby_player_count'] ?? 4) : 4;

                return [
                    'game' => $session->game,
                    'session_id' => $session->public_id,
                    'version' => $session->version,
                    'status' => $session->status,
                    'player_count' => count($players),
                    'capacity' => $capacity,
                    'is_player' => in_array($request->user()->id, $players, true),
                    'can_join' => $session->status === 'lobby'
                        && count($players) < $capacity
                        && !in_array($request->user()->id, $players, true),
                ];
            });

        $party = GameSession::where('room_id', $room->id)
            ->whereIn('game', ['spy', 'truth_or_dare'])
            ->where('status', 'active')
            ->latest('id')->get()->unique('game')->map(function (GameSession $session) use ($request) {
                return [
                    'game' => $session->game,
                    'session_id' => $session->public_id,
                    'version' => null,
                    'status' => 'active',
                    'player_count' => $session->players()->count(),
                    'capacity' => null,
                    'is_player' => $session->players()->where('user_id', $request->user()->id)->exists(),
                    'can_join' => false,
                ];
            });

        return response()->json(['games' => $boards->concat($party)
            ->sortBy(fn ($game) => $game['status'] === 'active' ? 0 : 1)
            ->values()]);
    }
}
