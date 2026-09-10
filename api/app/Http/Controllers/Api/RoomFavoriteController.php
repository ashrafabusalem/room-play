<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\RoomResource;
use App\Models\Room;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class RoomFavoriteController extends Controller
{
    public function index(Request $request)
    {
        return RoomResource::collection(Room::whereNull('closed_at')
            ->whereIn('id', DB::table('room_favorites')->where('user_id', $request->user()->id)->select('room_id'))
            ->with(['host', 'members.user', 'seats.user'])->latest()->get());
    }

    public function store(Request $request, Room $room)
    {
        abort_if($room->closed_at, 404);
        DB::table('room_favorites')->insertOrIgnore(['user_id' => $request->user()->id, 'room_id' => $room->id]);
        return response()->json(['saved' => true]);
    }

    public function destroy(Request $request, Room $room)
    {
        DB::table('room_favorites')->where(['user_id' => $request->user()->id, 'room_id' => $room->id])->delete();
        return response()->json(['saved' => false]);
    }
}
