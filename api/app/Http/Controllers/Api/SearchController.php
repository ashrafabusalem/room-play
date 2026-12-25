<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\RoomResource;
use App\Models\FriendRequest;
use App\Models\Room;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SearchController
{
    public function __invoke(Request $request): JsonResponse
    {
        $term = trim((string) $request->query('q'));
        abort_if(mb_strlen($term) < 2, 422, 'Enter at least 2 characters.');
        $viewerId = $request->user()->id;
        $users = User::whereKeyNot($viewerId)->whereNull('blocked_at')
            ->where(fn ($query) => $query->where('name', 'like', "%{$term}%")->orWhere('public_id', $term))
            ->whereNotExists(fn ($query) => $query->selectRaw('1')->from('user_blocks')
                ->where(fn ($blocks) => $blocks->whereColumn('blocker_id', 'users.id')->where('blocked_id', $viewerId)
                    ->orWhere(fn ($reverse) => $reverse->where('blocker_id', $viewerId)->whereColumn('blocked_id', 'users.id'))))
            ->limit(20)->get();
        $userIds = $users->modelKeys();
        $friendships = FriendRequest::whereIn('status', ['accepted', 'pending'])
            ->where(fn ($query) => $query
                ->where(fn ($sent) => $sent->where('requester_id', $viewerId)->whereIn('addressee_id', $userIds))
                ->orWhere(fn ($received) => $received->where('addressee_id', $viewerId)->whereIn('requester_id', $userIds)))
            ->get()->keyBy(fn (FriendRequest $friendship) => $friendship->requester_id === $viewerId
                ? $friendship->addressee_id
                : $friendship->requester_id);
        $rooms = Room::whereNull('closed_at')
            ->where(fn ($query) => $query->where('name', 'like', "%{$term}%")->orWhere('public_id', $term))
            ->with(['host', 'members.user', 'seats.user'])->limit(20)->get();

        return response()->json([
            'users' => $users->map(function (User $user) use ($friendships, $viewerId) {
                $friendship = $friendships->get($user->id);

                return [
                    'id' => $user->public_id,
                    'name' => $user->name,
                    'level' => $user->level,
                    'avatar_url' => $user->avatarUrl(),
                    'is_online' => $user->isVisiblyOnline(),
                    'friendship_status' => $friendship?->status,
                    'friend_request_direction' => $friendship?->status === 'pending'
                        ? ($friendship->requester_id === $viewerId ? 'sent' : 'received')
                        : null,
                ];
            })->values(),
            'rooms' => RoomResource::collection($rooms)->resolve(),
        ]);
    }
}
