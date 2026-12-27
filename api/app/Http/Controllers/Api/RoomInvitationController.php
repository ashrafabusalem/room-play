<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\RoomResource;
use App\Models\Room;
use App\Models\RoomBan;
use App\Models\RoomInvitation;
use App\Models\RoomMember;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Services\InAppNotifier;

class RoomInvitationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $items = RoomInvitation::where('invitee_id', $request->user()->id)->where('status', 'pending')
            ->whereHas('room', fn ($q) => $q->whereNull('closed_at'))
            ->whereHas('inviter', fn ($q) => $q->whereNull('blocked_at'))
            ->with(['room.host', 'room.members.user', 'room.seats.user', 'inviter'])->latest()->get();
        return response()->json(['invitations' => $items->map(fn ($invite) => [
            'id' => (string) $invite->id,
            'room' => (new RoomResource($invite->room))->resolve(),
            'inviter' => ['id' => $invite->inviter->public_id, 'name' => $invite->inviter->name, 'avatar_url' => $invite->inviter->avatarUrl()],
            'created_at' => $invite->created_at->toISOString(),
        ])->values()]);
    }

    public function store(Request $request, Room $room, User $user): JsonResponse
    {
        abort_if($room->closed_at, 404);
        abort_unless(RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->whereIn('role', ['host', 'moderator'])->exists(), 403, 'Only the host or a moderator can invite members.');
        abort_if($request->user()->is($user), 422, 'You are already here.');
        abort_if($user->blocked_at || $user->trashed(), 404);
        abort_if(RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->exists(), 409, 'This user is already in the room.');
        abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $user->id])->exists(), 403, 'This user cannot enter the room yet.');
        abort_if(DB::table('user_blocks')->where(fn ($q) => $q
            ->where(['blocker_id' => $request->user()->id, 'blocked_id' => $user->id])
            ->orWhere(['blocker_id' => $user->id, 'blocked_id' => $request->user()->id]))->exists(), 403);
        $pending = RoomInvitation::where(['room_id' => $room->id, 'invitee_id' => $user->id, 'status' => 'pending'])->first();
        if ($pending) {
            return response()->json(['invitation_id' => (string) $pending->id, 'already_pending' => true]);
        }
        $invite = RoomInvitation::updateOrCreate(
            ['room_id' => $room->id, 'invitee_id' => $user->id],
            ['inviter_id' => $request->user()->id, 'status' => 'pending', 'responded_at' => null],
        );
        app(InAppNotifier::class)->send($user, 'room_invitation', $request->user(), ['invitation_id'=>(string)$invite->id,'room_id'=>$room->public_id,'room_name'=>$room->name]);
        return response()->json(['invitation_id' => (string) $invite->id], 201);
    }

    public function respond(Request $request, RoomInvitation $invitation): JsonResponse
    {
        abort_unless($invitation->invitee_id === $request->user()->id && $invitation->status === 'pending', 403);
        $data = $request->validate(['accept' => ['required', 'boolean']]);
        if (! $data['accept']) {
            $invitation->update(['status' => 'declined', 'responded_at' => now()]);
            return response()->json(['message' => 'Invitation declined.']);
        }

        $room = DB::transaction(function () use ($request, $invitation) {
            $room = Room::lockForUpdate()->findOrFail($invitation->room_id);
            abort_if($room->closed_at, 404);
            abort_if($room->is_locked, 403, 'This room is locked.');
            abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403, 'You cannot enter this room yet.');
            abort_if(RoomMember::where('room_id', $room->id)->count() >= $room->max_members, 409, 'This room is full.');
            RoomMember::updateOrCreate(['room_id' => $room->id, 'user_id' => $request->user()->id], ['last_seen_at' => now()]);
            $invitation->update(['status' => 'accepted', 'responded_at' => now()]);
            return $room;
        });
        return response()->json(['room' => (new RoomResource($room))->resolve()]);
    }

}
