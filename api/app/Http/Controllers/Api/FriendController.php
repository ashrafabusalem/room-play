<?php

namespace App\Http\Controllers\Api;

use App\Events\FriendRequestArrived;
use App\Http\Controllers\Controller;
use App\Models\FriendRequest;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Services\InAppNotifier;

class FriendController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $id = $request->user()->id;
        $rows = FriendRequest::where('status', 'accepted')
            ->where(fn ($q) => $q->where('requester_id', $id)->orWhere('addressee_id', $id))
            ->with(['requester', 'addressee'])->latest('responded_at')->get();
        $friends = $rows->map(fn (FriendRequest $row) => $row->requester_id === $id ? $row->addressee : $row->requester)
            ->filter(fn (?User $user) => $user && !$user->blocked_at);
        return response()->json(['friends' => $friends->map(function (User $user) use ($id) {
            $online = $user->isVisiblyOnline();
            $room = $online ? \App\Models\Room::whereNull('closed_at')->where('is_locked', false)
                ->whereHas('members', fn ($q) => $q->where('user_id', $user->id))
                ->whereNotIn('id', \App\Models\RoomBan::active()->where('user_id', $id)->select('room_id'))
                ->orderByDesc(\App\Models\RoomMember::select('last_seen_at')->whereColumn('room_id', 'rooms.id')
                    ->where('user_id', $user->id)->limit(1))->first() : null;
            return [...$this->user($user), 'is_online' => $online,
                'room_id' => $room?->public_id, 'room_name' => $room?->name];
        })->sortByDesc('is_online')->values()]);
    }

    public function requests(Request $request): JsonResponse
    {
        $rows = FriendRequest::where('addressee_id', $request->user()->id)->where('status', 'pending')
            ->whereHas('requester', fn ($q) => $q->whereNull('blocked_at'))->with('requester')->latest()->get();
        return response()->json(['requests' => $rows->map(fn ($row) => [
            'id' => (string) $row->id, 'user' => $this->user($row->requester), 'created_at' => $row->created_at->toISOString(),
        ])->values()]);
    }

    public function followers(Request $request): JsonResponse
    {
        return response()->json(['users' => $request->user()->followers()->whereNull('users.blocked_at')->latest('user_follows.created_at')->get()->map(fn ($u) => $this->user($u))->values()]);
    }

    public function following(Request $request): JsonResponse
    {
        return response()->json(['users' => $request->user()->following()->whereNull('users.blocked_at')->latest('user_follows.created_at')->get()->map(fn ($u) => $this->user($u))->values()]);
    }

    public function removeFollower(Request $request, User $user): JsonResponse
    {
        $request->user()->followers()->detach($user->id);
        return response()->json(['ok' => true]);
    }

    public function profileSocial(Request $request, User $user, string $kind): JsonResponse
    {
        abort_if($user->blocked_at || $user->trashed(), 404);
        abort_unless(in_array($kind, ['friends', 'followers', 'following'], true), 404);
        $viewer = $request->user();
        $excluded = DB::table('user_blocks')->where('blocker_id', $viewer->id)->pluck('blocked_id')
            ->merge(DB::table('user_blocks')->where('blocked_id', $viewer->id)->pluck('blocker_id'));
        abort_if($excluded->contains($user->id), 403);

        $users = match ($kind) {
            'followers' => $user->followers()->latest('user_follows.created_at')->get(),
            'following' => $user->following()->latest('user_follows.created_at')->get(),
            default => FriendRequest::where('status', 'accepted')
                ->where(fn ($q) => $q->where('requester_id', $user->id)->orWhere('addressee_id', $user->id))
                ->with(['requester', 'addressee'])->latest('responded_at')->get()
                ->map(fn ($row) => $row->requester_id === $user->id ? $row->addressee : $row->requester),
        };
        return response()->json(['users' => $users
            ->filter(fn ($person) => $person && !$person->blocked_at && !$person->trashed() && !$excluded->contains($person->id))
            ->map(fn ($person) => $this->user($person))->values()]);
    }

    public function store(Request $request, User $user): JsonResponse
    {
        $me = $request->user();
        abort_if($me->is($user), 422, 'You cannot add yourself.');
        abort_if(DB::table('user_blocks')->where(fn ($q) => $q->where(['blocker_id' => $me->id, 'blocked_id' => $user->id])->orWhere(['blocker_id' => $user->id, 'blocked_id' => $me->id]))->exists(), 403);
        $existing = FriendRequest::where(fn ($q) => $q
            ->where(['requester_id' => $me->id, 'addressee_id' => $user->id])
            ->orWhere(['requester_id' => $user->id, 'addressee_id' => $me->id]))->first();
        abort_if($existing?->status === 'accepted', 409, 'You are already friends.');
        abort_if($existing?->status === 'pending', 409, 'A friend request already exists.');
        if ($existing) $existing->delete();
        $friendRequest = FriendRequest::create(['requester_id' => $me->id, 'addressee_id' => $user->id]);
        app(InAppNotifier::class)->send($user, 'friend_request', $me, ['request_id'=>(string)$friendRequest->id,'user_id'=>$me->public_id]);
        try {
            FriendRequestArrived::dispatch($user->public_id, $friendRequest->id);
        } catch (\Throwable $exception) {
            report($exception); // The foreground poll still finds pending requests.
        }
        return response()->json(['request_id' => (string) $friendRequest->id], 201);
    }

    public function respond(Request $request, FriendRequest $friendRequest): JsonResponse
    {
        abort_unless($friendRequest->addressee_id === $request->user()->id && $friendRequest->status === 'pending', 403);
        $data = $request->validate(['accept' => ['required', 'boolean']]);
        $friendRequest->update(['status' => $data['accept'] ? 'accepted' : 'declined', 'responded_at' => now()]);
        if ($data['accept']) app(InAppNotifier::class)->send($friendRequest->requester, 'friend_accepted', $request->user(), ['user_id'=>$request->user()->public_id]);
        return response()->json(['message' => $data['accept'] ? 'Friend request accepted.' : 'Friend request declined.']);
    }

    public function destroy(Request $request, User $user): JsonResponse
    {
        FriendRequest::where('status', 'accepted')->where(fn ($q) => $q
            ->where(['requester_id' => $request->user()->id, 'addressee_id' => $user->id])
            ->orWhere(['requester_id' => $user->id, 'addressee_id' => $request->user()->id]))->delete();
        return response()->json(['message' => 'Friend removed.']);
    }

    private function user(User $user): array
    {
        return ['id' => $user->public_id, 'name' => $user->name, 'level' => $user->level, 'is_online' => $user->isVisiblyOnline(), 'avatar_url' => $user->avatarUrl(), 'avatar_frame' => $user->avatarFrame()];
    }
}
