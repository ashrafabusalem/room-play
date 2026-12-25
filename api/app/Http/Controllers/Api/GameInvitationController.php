<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\{AppNotification, FriendRequest, Room, RoomMember, User};
use App\Services\InAppNotifier;
use Illuminate\Http\{JsonResponse, Request};
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

final class GameInvitationController extends Controller
{
    public function store(Request $request, Room $room, User $user): JsonResponse
    {
        $data = $request->validate(['game' => ['required', Rule::in(['pool','ludo','spy','truth_or_dare','cards'])]]);
        return DB::transaction(function () use ($request, $room, $user, $data) {
            $room = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $sender = $request->user();
            abort_if($room->closed_at || $user->blocked_at || $sender->is($user), 422);
            abort_unless(RoomMember::where(['room_id'=>$room->id,'user_id'=>$sender->id])->exists(), 403);
            abort_if($sender->blockedUsers()->whereKey($user->id)->exists() || $user->blockedUsers()->whereKey($sender->id)->exists(), 403);
            $member = RoomMember::where(['room_id'=>$room->id,'user_id'=>$user->id])->exists();
            $friend = FriendRequest::where('status','accepted')->where(fn ($q) => $q
                ->where(['requester_id'=>$sender->id,'addressee_id'=>$user->id])
                ->orWhere(['requester_id'=>$user->id,'addressee_id'=>$sender->id]))->exists();
            abort_unless($member || $friend, 403);
            // Collapse repeated taps and cap repeated invitations to this person.
            $recent = AppNotification::where('user_id',$user->id)->where('actor_id',$sender->id)
                ->where('type','game_invitation')->where('created_at','>',now()->subMinute())
                ->where('data->room_id',$room->public_id)->where('data->game',$data['game'])->first();
            if (!$recent) app(InAppNotifier::class)->send($user,'game_invitation',$sender,[
                'room_id'=>$room->public_id,'room_name'=>$room->name,'game'=>$data['game'],
                'expires_at'=>now()->addMinutes(15)->toISOString(),
            ]);
            return response()->json(['sent'=>true]);
        });
    }
}
