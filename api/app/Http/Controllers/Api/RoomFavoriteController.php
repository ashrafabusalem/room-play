<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\RoomResource;
use App\Models\Room;
use App\Models\User;
use App\Services\InAppNotifier;
use App\Services\RoomActivity;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class RoomFavoriteController extends Controller
{
    public function index(Request $request)
    {
        return RoomResource::collection(Room::whereNull('closed_at')->where('host_user_id','!=',$request->user()->id)
            ->whereIn('id', DB::table('room_favorites')->where('user_id', $request->user()->id)->select('room_id'))
            ->with(['host', 'members.user', 'seats.user'])->latest()->get());
    }

    public function store(Request $request, Room $room, InAppNotifier $notifier)
    {
        abort_if($room->closed_at, 404);
        abort_if($room->host_user_id === $request->user()->id,422,'Your own room is already in My rooms.');
        $added = DB::table('room_favorites')->insertOrIgnore(['user_id' => $request->user()->id, 'room_id' => $room->id]);
        if ($added && $room->host_user_id !== $request->user()->id) {
            $notifier->send($room->host, 'room_favorited', $request->user(), [
                'room_id' => $room->public_id,
                'room_name' => $room->name,
            ]);
            app(RoomActivity::class)->publish($room, $request->user(), 'room_favorited');
        }
        return response()->json(['saved' => true]);
    }

    public function followers(Request $request, Room $room)
    {
        abort_unless($room->host_user_id === $request->user()->id, 403);
        $users = User::whereIn('id', DB::table('room_favorites')->where('room_id', $room->id)->select('user_id'))
            ->orderBy('name')->get();

        return response()->json(['users' => $users->map(fn (User $user) => [
            'id' => $user->public_id,
            'name' => $user->name,
            'avatar_url' => $user->avatarUrl(),
        ])->values()]);
    }

    public function destroy(Request $request, Room $room)
    {
        DB::table('room_favorites')->where(['user_id' => $request->user()->id, 'room_id' => $room->id])->delete();
        return response()->json(['saved' => false]);
    }
}
