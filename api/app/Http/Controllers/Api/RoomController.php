<?php

namespace App\Http\Controllers\Api;

use App\Events\RoomMessageSent;
use App\Events\RoomStateChanged;
use App\Http\Controllers\Controller;
use App\Http\Resources\RoomMessageResource;
use App\Http\Resources\RoomResource;
use App\Models\Room;
use App\Models\RoomBan;
use App\Models\RoomMember;
use App\Models\RoomGroupMember;
use App\Models\RoomMessage;
use App\Models\RoomSeat;
use App\Models\User;
use App\Services\InAppNotifier;
use App\Services\RoomPresence;
use App\Services\RoomActivity;
use App\Support\CountryCodes;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class RoomController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'scope' => ['sometimes', Rule::in(['mine', 'recent'])],
            'filter' => ['sometimes', Rule::in(['recommended', 'pk', 'games', 'live', 'wedding', 'cinema', 'courtroom'])],
            'country' => ['sometimes', Rule::in(CountryCodes::all())],
        ]);
        $scope = $data['scope'] ?? null;
        $rooms = Room::select('rooms.*')->whereNull('closed_at')
            ->with(['host', 'members.user', 'seats.user'])->withCount('groupMembers');
        if ($scope === 'mine') {
            $userId = $request->user()->id;
            $rooms->where(fn ($query) => $query->where('host_user_id', $userId)
                ->orWhereHas('groupMembers', fn ($members) => $members->where('user_id', $userId)));
        }
        if ($scope === 'recent') {
            $rooms->join('room_visits', 'room_visits.room_id', '=', 'rooms.id')
                ->where('room_visits.user_id', $request->user()->id)
                ->orderByDesc('room_visits.last_entered_at')->orderByDesc('rooms.id');
        }
        if (isset($data['country'])) {
            $rooms->where('country_code', strtoupper($data['country']));
        }
        switch ($data['filter'] ?? 'recommended') {
            case 'wedding':
            case 'cinema':
            case 'courtroom':
                $rooms->where('room_type', $data['filter']);
                break;
            case 'pk':
                $rooms->whereHas('boardGameSessions', fn ($sessions) => $sessions
                    ->whereIn('game', ['pool', 'ludo'])->where('status', 'active'));
                break;
            case 'games':
                $rooms->where(fn ($query) => $query->where('tag', 'gaming')
                    ->orWhereHas('boardGameSessions', fn ($sessions) => $sessions->whereIn('status', ['lobby', 'active'])));
                break;
            case 'live':
                $rooms->whereHas('members', fn ($members) => $members->where('last_seen_at', '>=', now()->subSeconds(90)));
                break;
        }
        if ($scope === 'mine') {
            // Paginate after putting the owner's room first. Otherwise a user
            // with many joined rooms may not see their own room on page one.
            $rooms->orderByRaw('CASE WHEN host_user_id = ? THEN 0 ELSE 1 END', [$request->user()->id]);
        }
        $rooms = $rooms->orderByDesc('is_featured')->withCount('members')
            ->orderByDesc('members_count')->latest()->paginate(30);

        return RoomResource::collection($rooms);
    }

    public function countries(): JsonResponse
    {
        $counts = Room::whereNull('closed_at')->whereNotNull('country_code')
            ->selectRaw('country_code, count(*) as room_count')
            ->groupBy('country_code')->pluck('room_count', 'country_code');
        return response()->json(['countries' => CountryCodes::catalog($counts->all())]);
    }

    public function countryCatalog(): JsonResponse
    {
        return response()->json(['countries' => CountryCodes::catalog()]);
    }

    public function show(Room $room): RoomResource
    {
        abort_if($room->closed_at, 404);

        if (RoomPresence::releaseStaleSeats($room)) $room->increment('state_version');

        RoomMember::where('room_id', $room->id)->where('user_id', request()->user()->id)
            ->where('last_seen_at', '<', now()->subSeconds(30))->update(['last_seen_at' => now()]);

        $invitation = DB::table('room_speaker_invitations as invitation')
            ->join('users as inviter', 'inviter.id', '=', 'invitation.invited_by')
            ->where('invitation.room_id', $room->id)
            ->where('invitation.user_id', request()->user()->id)
            ->where('invitation.expires_at', '>', now())
            ->first(['invitation.token', 'inviter.name as invited_by', 'invitation.position']);

        return (new RoomResource($room))->additional(['speaker_invitation' => $invitation]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:80'],
            'language' => ['required', Rule::in(['EN', 'AR'])],
            'tag' => ['sometimes', Rule::in(['chatting', 'gaming', 'music', 'party'])],
            'room_type' => ['sometimes', Rule::in(Room::TYPES)],
            'description' => ['nullable', 'string', 'max:300'],
            'country_code' => ['nullable', Rule::in(CountryCodes::all())],
            'seat_count' => ['sometimes', 'integer', Rule::in(Room::SEAT_COUNTS)],
        ]);
        if (($data['room_type'] ?? 'normal') === 'courtroom' && ($data['seat_count'] ?? 10) < 6) {
            throw ValidationException::withMessages(['seat_count'=>'Courtrooms need at least six seats.']);
        }
        if (!empty($data['country_code'])) $data['country_code'] = strtoupper($data['country_code']);

        if (Room::where('host_user_id', $request->user()->id)->whereNull('closed_at')->exists()) {
            throw ValidationException::withMessages(['name' => 'You already host an active room.']);
        }

        $room = DB::transaction(function () use ($data, $request) {
            $room = Room::create([...$data, 'host_user_id' => $request->user()->id]);
            RoomMember::create(['room_id' => $room->id, 'user_id' => $request->user()->id, 'role' => 'host']);
            RoomGroupMember::create(['room_id' => $room->id, 'user_id' => $request->user()->id]);
            foreach (range(1, $room->seat_count) as $position) {
                RoomSeat::create(['room_id' => $room->id, 'position' => $position]);
            }

            return $room;
        });

        return response()->json(['room' => (new RoomResource($room))->resolve()], 201);
    }

    public function join(Request $request, Room $room): JsonResponse
    {
        $chatAfterId = (int) RoomMessage::where('room_id',$room->id)->max('id');
        $request->validate([
            'as_audience' => ['sometimes', 'boolean'],
            'pin' => ['nullable', 'digits:6'],
            'entrance_style' => ['sometimes', 'string', 'in:nova,royal,pulse,off'],
        ]);
        $this->assertOpen($room);
        abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403, 'You cannot enter this room yet.');
        DB::transaction(function () use ($request, $room) {
            $locked = Room::lockForUpdate()->findOrFail($room->id);
            $this->assertOpen($locked);
            RoomPresence::releaseStaleSeats($locked);
            $member = RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->first();
            abort_if($locked->is_locked && $locked->host_user_id !== $request->user()->id && !$member, 403, 'This room is locked.');
            if ($locked->pin_hash !== null && $locked->host_user_id !== $request->user()->id && !$member) {
                $key = 'room-pin:'.$locked->id.':'.$request->user()->id.':'.$request->ip();
                abort_if(RateLimiter::tooManyAttempts($key, 5), 429, 'Too many room PIN attempts. Try later.');
                if (!is_string($request->input('pin')) || !Hash::check($request->input('pin'), $locked->pin_hash)) {
                    if ($request->filled('pin')) RateLimiter::hit($key, 600);
                    throw ValidationException::withMessages(['pin' => 'Invalid or missing room PIN.']);
                }
                RateLimiter::clear($key);
            }
            $count = RoomMember::where('room_id', $room->id)
                ->where(fn ($q) => $q->whereNull('last_seen_at')
                    ->orWhere('last_seen_at', '>=', now()->subSeconds(90)))->count();
            abort_if(!$member && $count >= $locked->max_members, 409, 'This room is full.');
            if (!$member || $request->boolean('as_audience')) {
                RoomSeat::where('room_id', $room->id)->where('user_id', $request->user()->id)
                    ->update(['user_id' => null, 'mic_muted' => true]);
            }
            // A retry or reopening a minimized room is the same visit. Give a
            // fresh visit its own ID even if the previous exit fell between polls.
            $presence = [
                'last_seen_at' => now(),
                'role' => $locked->host_user_id === $request->user()->id ? 'host' : ($member?->role ?? 'member'),
            ];
            if (!$member?->entrance_id || $member->last_seen_at?->lt(now()->subSeconds(90))) {
                $presence['entrance_style'] = $request->input('entrance_style', 'nova');
                $presence['entrance_id'] = bin2hex(random_bytes(8));
            }
            RoomMember::updateOrCreate(['room_id' => $room->id, 'user_id' => $request->user()->id], $presence);
            DB::table('room_visits')->upsert([
                'user_id' => $request->user()->id,
                'room_id' => $locked->id,
                'last_entered_at' => now()->format('Y-m-d H:i:s.u'),
            ], ['user_id', 'room_id'], ['last_entered_at']);
        });

        $response = $this->state($room, true);
        $payload = $response->getData(true);
        $payload['chat_after_id'] = $chatAfterId;
        $response->setData($payload);
        return $response;
    }

    public function joinGroup(Request $request, Room $room): JsonResponse
    {
        $this->assertOpen($room);
        abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403);
        $created = DB::transaction(function () use ($request, $room) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertOpen($room->fresh());
            $exists = RoomGroupMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists();
            abort_if(!$exists && RoomGroupMember::where('room_id', $room->id)->count() >= 1000, 409, 'Group is full.');
            $pending = DB::table('room_group_join_requests')->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->first();
            if (!$exists && !in_array($pending?->status, ['pending', 'invited'], true)) {
                DB::table('room_group_join_requests')->updateOrInsert(
                    ['room_id' => $room->id, 'user_id' => $request->user()->id],
                    ['status' => 'pending', 'invited_by' => null, 'updated_at' => now(), 'created_at' => now()],
                );
                return true;
            }
            return false;
        });
        if ($created) {
            app(RoomActivity::class)->notifyManagers($room, $request->user(), 'room_membership_requested');
            app(RoomActivity::class)->publish($room, $request->user(), 'membership_requested');
        }
        return $this->state($room, $created);
    }

    public function groupRequests(Request $request, Room $room): JsonResponse
    {
        $this->assertModerator($request, $room);
        $users = User::query()->join('room_group_join_requests as requests', 'users.id', '=', 'requests.user_id')
            ->where('requests.room_id', $room->id)->where('requests.status', 'pending')
            ->whereNull('users.blocked_at')->whereNull('users.deleted_at')
            ->orderBy('requests.created_at')->get(['users.*']);

        return response()->json(['users' => $users->map(fn (User $user) => [
            'id' => $user->public_id, 'name' => $user->name, 'level' => $user->level,
            'avatar_url' => $user->avatarUrl(),
        ])->values()]);
    }

    public function respondGroupRequest(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        $data = $request->validate(['accept' => ['required', 'boolean']]);
        DB::transaction(function () use ($room, $user, $data) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertOpen($locked);
            $pending = DB::table('room_group_join_requests')->where('room_id', $room->id)
                ->where('user_id', $user->id)->where('status', 'pending')->first();
            abort_unless($pending, 404);
            if ($data['accept']) {
                abort_if($user->blocked_at || $user->trashed(), 403);
                abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $user->id])->exists(), 403);
                $exists = RoomGroupMember::where(['room_id' => $room->id, 'user_id' => $user->id])->exists();
                abort_if(!$exists && RoomGroupMember::where('room_id', $room->id)->count() >= 1000, 409, 'Group is full.');
                RoomGroupMember::firstOrCreate(['room_id' => $room->id, 'user_id' => $user->id]);
            }
            DB::table('room_group_join_requests')->where('id', $pending->id)
                ->update(['status' => $data['accept'] ? 'accepted' : 'declined', 'updated_at' => now()]);
        });
        app(InAppNotifier::class)->send($user, $data['accept'] ? 'room_membership_accepted' : 'room_membership_declined', $request->user(), [
            'room_id' => $room->public_id, 'room_name' => $room->name, 'member_name' => $user->name,
        ]);
        if ($data['accept']) app(RoomActivity::class)->publish($room, $user, 'membership_accepted');
        return $this->state($room, true);
    }

    public function grantGroupMembership(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        $created = DB::transaction(function () use ($room, $user, $request) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertOpen($locked);
            abort_if($user->blocked_at || $user->trashed(), 403);
            abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $user->id])->exists(), 403);
            abort_unless(RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->exists(), 422,
                'The user must be in the room first.');
            $exists = RoomGroupMember::where(['room_id' => $room->id, 'user_id' => $user->id])->exists();
            abort_if(!$exists && RoomGroupMember::where('room_id', $room->id)->count() >= 1000, 409, 'Group is full.');
            if ($exists) return false;
            $pending = DB::table('room_group_join_requests')->where(['room_id' => $room->id, 'user_id' => $user->id])->first();
            if ($pending?->status === 'invited') return false;
            // A visitor must accept an invitation before gaining lasting membership.
            DB::table('room_group_join_requests')->updateOrInsert(
                ['room_id' => $room->id, 'user_id' => $user->id],
                ['status' => 'invited', 'invited_by' => $request->user()->id, 'created_at' => now(), 'updated_at' => now()],
            );
            return true;
        });
        if ($created) {
            app(InAppNotifier::class)->send($user, 'room_membership_invited', $request->user(), [
                'room_id' => $room->public_id, 'room_name' => $room->name,
            ]);
            app(RoomActivity::class)->publish($room, $request->user(), 'membership_invited', ['target_name' => $user->name]);
        }
        return $this->state($room, true);
    }

    public function membershipInvitations(Request $request): JsonResponse
    {
        $invitations = DB::table('room_group_join_requests')->join('rooms', 'rooms.id', '=', 'room_group_join_requests.room_id')
            ->where('room_group_join_requests.user_id', $request->user()->id)->where('status', 'invited')
            ->whereNull('rooms.closed_at')->select('room_group_join_requests.*')->get();
        return response()->json(['invitations' => $invitations->filter(fn ($item) =>
            !RoomBan::active()->where(['room_id' => $item->room_id, 'user_id' => $request->user()->id])->exists()
        )->map(function ($item) {
            $room = Room::find($item->room_id);
            $inviter = User::find($item->invited_by);
            return ['id' => (string) $item->id, 'updated_at' => $item->updated_at,
                'room_id' => $room->public_id, 'room_name' => $room->name,
                'inviter_name' => $inviter?->name ?? $room->host->name];
        })->values()]);
    }

    public function respondMembershipInvitation(Request $request, Room $room): JsonResponse
    {
        $data = $request->validate(['accept' => ['required', 'boolean']]);
        DB::transaction(function () use ($request, $room, $data) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertOpen($locked);
            $pending = DB::table('room_group_join_requests')->where([
                'room_id' => $room->id, 'user_id' => $request->user()->id, 'status' => 'invited',
            ])->first();
            abort_unless($pending, 404);
            if ($data['accept']) {
                abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403);
                $exists = RoomGroupMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists();
                abort_if(!$exists && RoomGroupMember::where('room_id', $room->id)->count() >= 1000, 409, 'Group is full.');
                RoomGroupMember::firstOrCreate(['room_id' => $room->id, 'user_id' => $request->user()->id]);
            }
            DB::table('room_group_join_requests')->where('id', $pending->id)
                ->update(['status' => $data['accept'] ? 'accepted' : 'declined', 'updated_at' => now()]);
        });
        app(RoomActivity::class)->notifyManagers($room, $request->user(), $data['accept'] ? 'room_membership_accepted' : 'room_membership_declined');
        if ($data['accept']) app(RoomActivity::class)->publish($room, $request->user(), 'membership_accepted');
        return $this->state($room, true);
    }

    public function leaveGroup(Request $request, Room $room): JsonResponse
    {
        abort_if($room->host_user_id === $request->user()->id, 403, 'The owner must close the room.');
        DB::transaction(function () use ($request, $room) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            RoomSeat::where(['room_id' => $room->id, 'user_id' => $request->user()->id])
                ->update(['user_id' => null, 'mic_muted' => true]);
            RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->delete();
            DB::table('room_speaker_invitations')->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->delete();
            RoomGroupMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->delete();
            DB::table('room_group_join_requests')->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->delete();
        });
        return $this->state($room, true);
    }

    public function groupMembers(Request $request, Room $room): JsonResponse
    {
        $this->assertOpen($room);
        $id = $request->user()->id;
        abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $id])->exists(), 403);
        $members = $room->groupMembers()->with('user')
            ->whereNotIn('user_id', DB::table('user_blocks')->select('blocked_id')->where('blocker_id', $id))
            ->whereNotIn('user_id', DB::table('user_blocks')->select('blocker_id')->where('blocked_id', $id))
            ->orderBy('created_at')->get();
        return response()->json(['members' => $members->filter(fn ($member) => $member->user && !$member->user->blocked_at)
            ->map(fn ($member) => ['id' => $member->user->public_id, 'name' => $member->user->name,
                'level' => $member->user->level, 'avatar_url' => $member->user->avatarUrl(),
                'is_host' => $member->user_id === $room->host_user_id])->values()]);
    }

    public function leave(Request $request, Room $room): JsonResponse
    {
        DB::transaction(function () use ($request, $room) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            RoomSeat::where('room_id', $room->id)->where('user_id', $request->user()->id)->update(['user_id' => null, 'mic_muted' => true]);
            RoomMember::where('room_id', $room->id)->where('user_id', $request->user()->id)->delete();
        });

        return $this->state($room, true);
    }

    public function takeSeat(Request $request, Room $room, int $position): JsonResponse
    {
        $this->assertMember($request, $room);
        abort_unless($position >= 1 && $position <= $room->seat_count, 404);

        try {
            DB::transaction(function () use ($request, $room, $position) {
                $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
                $this->assertMember($request, $room);
                // Settings may have shrunk the layout while this request waited.
                abort_unless($position <= $locked->seat_count, 404);
                if ($locked->room_type === 'wedding' && $position <= 2) {
                    $assigned = $position === 1 ? $locked->wedding_groom_id : $locked->wedding_bride_id;
                    abort_unless($assigned && $assigned === $request->user()->id, 403, 'This seat is reserved for the assigned wedding role.');
                }
                if ($locked->room_type === 'courtroom' && isset(Room::COURTROOM_ROLES[$position])) {
                    $assigned = $locked->courtroom_roles[Room::COURTROOM_ROLES[$position]] ?? null;
                    abort_unless($assigned && $assigned === $request->user()->id, 403, 'This seat is reserved for its assigned courtroom role.');
                }
                if (RoomPresence::releaseStaleSeats($room)) {
                    $room->increment('state_version');
                }
                $seat = RoomSeat::where('room_id', $room->id)->where('position', $position)->lockForUpdate()->firstOrFail();
                abort_if($seat->is_locked && $locked->host_user_id !== $request->user()->id
                    && $seat->reserved_for_user_id !== $request->user()->id, 403, 'This seat is locked.');
                abort_if($seat->user_id && $seat->user_id !== $request->user()->id, 409, 'This seat is already occupied.');
                RoomSeat::where('room_id', $room->id)->where('user_id', $request->user()->id)->whereKeyNot($seat->id)->update(['user_id' => null, 'mic_muted' => true]);
                // Sitting down, here or elsewhere, ends the person's reservation.
                $this->releaseReservations($room->id, $request->user()->id);
                $seat->update(['user_id' => $request->user()->id, 'mic_muted' => true,
                    ...($seat->reserved_for_user_id ? ['is_locked' => false, 'reserved_for_user_id' => null] : [])]);
                RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])
                    ->update(['last_seen_at' => now()]);
            });
        } catch (QueryException) {
            abort(409, 'This seat changed. Try again.');
        }

        return $this->state($room, true);
    }

    public function inviteSpeaker(Request $request, Room $room, User $user): JsonResponse
    {
        $actor = $request->user();
        abort_if($actor->id === $user->id || $user->blocked_at, 422);
        DB::transaction(function () use ($room, $actor, $user) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertOpen($locked);
            abort_unless($this->canInviteSpeaker($locked, $actor, $user->id), 403);
            $this->assertWaitingSpeaker($locked, $user->id);
            RoomPresence::releaseStaleSeats($locked);
            $seat = $this->findSpeakerSeat($locked, $user->id);
            abort_unless($seat, 409, 'No microphone seat is available.');
            $recipient = ['room_id' => $locked->id, 'user_id' => $user->id];
            if (DB::table('room_speaker_invitations')->where($recipient)->where('expires_at', '>', now())->exists()) {
                return;
            }
            DB::table('room_speaker_invitations')->updateOrInsert($recipient, [
                'invited_by' => $actor->id,
                'token' => (string) Str::uuid(),
                'position' => $seat->position,
                'expires_at' => now()->addSeconds(45),
            ]);
        }, 3);

        return response()->json(['invited' => true]);
    }

    public function respondToSpeakerInvitation(Request $request, Room $room, string $invitation): JsonResponse
    {
        $data = $request->validate(['accept' => ['required', 'boolean']]);
        $userId = $request->user()->id;
        DB::transaction(function () use ($request, $room, $invitation, $data, $userId) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertMember($request, $locked);
            $pending = DB::table('room_speaker_invitations')->where([
                'room_id' => $locked->id, 'user_id' => $userId, 'token' => $invitation,
            ])->where('expires_at', '>', now());
            $offer = $pending->first();
            abort_unless($offer, 404, 'This invitation is no longer available.');
            if ($data['accept']) {
                $actor = User::find($offer->invited_by);
                abort_unless($actor && ! $actor->blocked_at && $this->canInviteSpeaker($locked, $actor, $userId), 403);
                $this->assertWaitingSpeaker($locked, $userId);
                RoomPresence::releaseStaleSeats($locked);
                $seat = $this->findSpeakerSeat($locked, $userId, $offer->position);
                abort_unless($seat, 409, 'No microphone seat is available.');
                $seat->update(['user_id' => $userId, 'mic_muted' => true]);
                RoomMember::where(['room_id' => $locked->id, 'user_id' => $userId])->update(['last_seen_at' => now()]);
            }
            $pending->delete();
        }, 3);

        return $this->state($room, $data['accept']);
    }

    private function canInviteSpeaker(Room $room, User $actor, int $recipientId): bool
    {
        if (\App\Services\RoomPermissions::manageGames($room, $actor)) {
            return true;
        }

        return $room->room_type === 'courtroom'
            && ($room->courtroom_roles['judge'] ?? null) === $actor->id
            && in_array($recipientId, $room->courtroom_roles ?? [], true)
            && RoomSeat::where(['room_id' => $room->id, 'position' => 1, 'user_id' => $actor->id])->exists();
    }

    private function assertWaitingSpeaker(Room $room, int $userId): void
    {
        abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $userId])->exists(), 403);
        abort_unless(RoomMember::where(['room_id' => $room->id, 'user_id' => $userId])
            ->where(fn ($query) => $query->whereNull('last_seen_at')->orWhere('last_seen_at', '>=', now()->subSeconds(90)))->exists(), 404);
        abort_if(RoomSeat::where(['room_id' => $room->id, 'user_id' => $userId])->exists(), 409);
    }

    private function findSpeakerSeat(Room $room, int $userId, ?int $preferred = null): ?RoomSeat
    {
        $roles = match ($room->room_type) {
            'wedding' => [1 => $room->wedding_groom_id, 2 => $room->wedding_bride_id],
            'courtroom' => array_map(fn ($role) => $room->courtroom_roles[$role] ?? null, Room::COURTROOM_ROLES),
            default => [],
        };
        $assigned = array_search($userId, $roles, true);
        $seats = RoomSeat::where('room_id', $room->id)
            ->where('position', '<=', $room->seat_count)
            ->whereNull('user_id')->where('is_locked', false)->where('mic_locked', false);
        if ($assigned !== false) {
            $seats->where('position', $assigned);
        } else {
            $seats->whereNotIn('position', array_keys($roles));
        }
        if ($preferred !== null) {
            $seats->orderByRaw('CASE WHEN position = ? THEN 0 ELSE 1 END', [$preferred]);
        }

        return $seats->orderBy('position')->first();
    }

    public function leaveSeat(Request $request, Room $room): JsonResponse
    {
        $reserve = $request->boolean('reserve');
        if ($reserve) $this->assertModerator($request, $room);
        $userId = $request->user()->id;
        DB::transaction(function () use ($room, $userId, $reserve) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $seat = RoomSeat::where(['room_id' => $room->id, 'user_id' => $userId])->lockForUpdate()->first();
            if (! $seat) return;
            if ($reserve) $this->releaseReservations($room->id, $userId);
            $seat->update(['user_id' => null, 'mic_muted' => true,
                ...($reserve ? ['is_locked' => true, 'reserved_for_user_id' => $userId] : [])]);
        });

        return $this->state($room, true);
    }

    /** Reopen any seat this person was keeping. */
    private function releaseReservations(int $roomId, int $userId): void
    {
        RoomSeat::where(['room_id' => $roomId, 'reserved_for_user_id' => $userId])
            ->update(['is_locked' => false, 'reserved_for_user_id' => null]);
    }

    public function microphone(Request $request, Room $room): JsonResponse
    {
        $data = $request->validate(['muted' => ['required', 'boolean']]);
        DB::transaction(function () use ($request, $room, $data) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertMember($request, $room);
            $seat = RoomSeat::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->first();
            abort_if(!$data['muted'] && $seat?->mic_locked, 403, 'This seat microphone is locked by a room manager.');
            $updated = RoomSeat::where('room_id', $room->id)->where('user_id', $request->user()->id)->update(['mic_muted' => $data['muted']]);
            abort_unless($updated, 409, 'Take a seat before using the microphone.');
        });

        return $this->state($room, true);
    }

    // Older APKs address the occupant; the lock still belongs to their current seat.
    public function lockMicrophone(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        abort_if($user->id === $room->host_user_id && $request->user()->id !== $room->host_user_id,403);
        $position = RoomSeat::where(['room_id'=>$room->id,'user_id'=>$user->id])->value('position');
        abort_unless($position, 409, 'Take a seat before locking its microphone.');
        return $this->lockSeatMicrophone($request, $room, (int)$position);
    }

    public function lockSeatMicrophone(Request $request, Room $room, int $position): JsonResponse
    {
        $this->assertModerator($request, $room);
        $data = $request->validate(['locked'=>['required','boolean']]);
        DB::transaction(function () use ($request,$room,$position,$data) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertModerator($request,$locked);
            $seat = RoomSeat::where(['room_id'=>$room->id,'position'=>$position])->lockForUpdate()->firstOrFail();
            $member = $seat->user_id ? RoomMember::where(['room_id'=>$room->id,'user_id'=>$seat->user_id])->first() : null;
            abort_if($request->user()->id !== $locked->host_user_id && ($seat->user_id === $locked->host_user_id || $member?->role === 'moderator'),403);
            $seat->update(['mic_locked'=>$data['locked'], ...($data['locked'] ? ['mic_muted'=>true] : [])]);
        });
        return $this->state($room,true);
    }

    public function lockSeat(Request $request, Room $room, int $position): JsonResponse
    {
        $this->assertModerator($request, $room);
        $data = $request->validate(['locked' => ['required', 'boolean']]);
        $seat = RoomSeat::where('room_id', $room->id)->where('position', $position)->firstOrFail();
        abort_if($data['locked'] && $seat->user_id, 409, 'Remove the occupant before locking this seat.');
        $seat->update(['is_locked' => $data['locked'], 'reserved_for_user_id' => null]);

        return $this->state($room, true);
    }

    public function muteSeat(Request $request, Room $room, int $position): JsonResponse
    {
        $this->assertModerator($request, $room);
        $seat = RoomSeat::where('room_id', $room->id)->where('position', $position)->firstOrFail();
        abort_unless($seat->user_id, 409, 'This seat is empty.');
        abort_if($seat->user_id === $room->host_user_id && $request->user()->id !== $room->host_user_id,
            403, 'A moderator cannot mute the host.');
        // Never switch another user's microphone on without their consent.
        $seat->update(['mic_muted' => true]);

        return $this->state($room, true);
    }

    /** Opens the seat someone is on; they stay in the room. */
    public function removeFromSeat(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        DB::transaction(function () use ($request, $room, $user) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertModerator($request, $locked);
            $role = RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->value('role');
            abort_if($request->user()->id !== $locked->host_user_id
                && ($user->id === $locked->host_user_id || $role === 'moderator'), 403);
            $seat = RoomSeat::where(['room_id' => $room->id, 'user_id' => $user->id])->lockForUpdate()->first();
            abort_unless($seat, 409, 'This person is not on a seat.');
            $seat->update(['user_id' => null, 'mic_muted' => true]);
        });

        return $this->state($room, true);
    }

    public function removeMember(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        abort_if($user->id === $room->host_user_id, 422, 'The host cannot be removed.');
        abort_unless(RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->exists(), 404);
        $data = $request->validate(['duration_minutes' => ['sometimes', 'integer', 'min:0', 'max:1440']]);
        $duration = $data['duration_minutes'] ?? 1440;
        DB::transaction(function () use ($room, $user, $request, $duration) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            if ($duration > 0) RoomBan::updateOrCreate(
                ['room_id' => $room->id, 'user_id' => $user->id],
                ['banned_by' => $request->user()->id, 'expires_at' => now()->addMinutes($duration)],
            );
            else RoomBan::where(['room_id' => $room->id, 'user_id' => $user->id])->delete();
            $this->releaseReservations($room->id, $user->id);
            RoomSeat::where(['room_id' => $room->id, 'user_id' => $user->id])->update(['user_id' => null, 'mic_muted' => true]);
            RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->delete();
            DB::table('room_speaker_invitations')->where(['room_id' => $room->id, 'user_id' => $user->id])->delete();
        });

        return $this->state($room, true);
    }

    public function banMember(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        abort_if($user->id === $room->host_user_id, 422, 'The host cannot be banned.');
        $data = $request->validate([
            'duration_minutes' => ['sometimes', 'integer', 'min:1', 'max:1440'],
            'permanent' => ['sometimes', 'boolean'],
        ]);
        DB::transaction(function () use ($request, $room, $user, $data) {
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $locked = $room->fresh();
            $this->assertModerator($request, $locked);
            $expiresAt = $request->boolean('permanent') ? null : now()->addMinutes($data['duration_minutes'] ?? 1440);
            RoomBan::updateOrCreate(
                ['room_id' => $room->id, 'user_id' => $user->id],
                ['banned_by' => $request->user()->id, 'expires_at' => $expiresAt],
            );
            $this->releaseReservations($room->id, $user->id);
            RoomSeat::where(['room_id' => $room->id, 'user_id' => $user->id])->update(['user_id' => null, 'mic_muted' => true]);
            RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->delete();
            DB::table('room_speaker_invitations')->where(['room_id' => $room->id, 'user_id' => $user->id])->delete();
        });

        return $this->state($room, true);
    }

    public function bans(Request $request, Room $room): JsonResponse
    {
        $this->assertModerator($request, $room);

        return response()->json(['users' => RoomBan::active()->where('room_id', $room->id)->with('user')->latest()->get()->map(fn ($ban) => [
            'id' => $ban->user->public_id,
            'name' => $ban->user->name,
            'avatar_url' => $ban->user->avatarUrl(),
            'expires_at' => $ban->expires_at?->toISOString(),
        ])->values()]);
    }

    public function unban(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertModerator($request, $room);
        RoomBan::where(['room_id' => $room->id, 'user_id' => $user->id])->delete();

        return response()->json(['message' => 'Room ban removed.']);
    }

    public function updateSettings(Request $request, Room $room): JsonResponse
    {
        $this->assertHost($request, $room);
        $data = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:80'],
            'language' => ['required', Rule::in(['EN', 'AR'])],
            'tag' => ['required', Rule::in(['chatting', 'gaming', 'music', 'party'])],
            'room_type' => ['sometimes', Rule::in(Room::TYPES)],
            'is_locked' => ['required', 'boolean'],
            'description' => ['nullable', 'string', 'max:300'],
            'country_code' => ['nullable', Rule::in(CountryCodes::all())],
            'seat_count' => ['sometimes', 'integer', Rule::in(Room::SEAT_COUNTS)],
        ]);
        if (($data['room_type'] ?? $room->room_type) === 'courtroom') {
            if (isset($data['seat_count']) && $data['seat_count'] < 6) throw ValidationException::withMessages(['seat_count'=>'Courtrooms need at least six seats.']);
            $data['seat_count'] = $data['seat_count'] ?? max(6, $room->seat_count);
        }
        if (!empty($data['country_code'])) $data['country_code'] = strtoupper($data['country_code']);
        DB::transaction(function () use ($room, $data) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertOpen($locked);
            if (isset($data['room_type']) && $data['room_type'] !== $locked->room_type) {
                $data['courtroom_roles'] = null;
                if ($data['room_type'] === 'courtroom') RoomSeat::where('room_id', $locked->id)->whereIn('position', array_keys(Room::COURTROOM_ROLES))->update(['user_id'=>null, 'mic_muted'=>true]);
                $data['wedding_groom_id'] = null;
                $data['wedding_bride_id'] = null;
                if ($data['room_type'] === 'wedding') RoomSeat::where('room_id', $locked->id)->where('position', '<=', 2)->update(['user_id'=>null, 'mic_muted'=>true]);
            }
            if (isset($data['seat_count'])) {
                // Removing seats vacates them, not the room or group membership.
                RoomSeat::where('room_id', $locked->id)->where('position', '>', $data['seat_count'])->delete();
                for ($position = 1; $position <= $data['seat_count']; $position++) {
                    RoomSeat::firstOrCreate(['room_id' => $locked->id, 'position' => $position]);
                }
            }
            $locked->update($data);
        });

        return $this->state($room, true);
    }

    public function showPin(Request $request, Room $room): JsonResponse
    {
        $this->assertModerator($request, $room);
        $pin = null;
        if ($room->pin_hash !== null && $room->pin_encrypted !== null) {
            try {
                $candidate = Crypt::decryptString($room->pin_encrypted);
                if (preg_match('/^[0-9]{6}$/', $candidate) && Hash::check($candidate, $room->pin_hash)) {
                    $pin = $candidate;
                }
            } catch (DecryptException $e) {
                // A legacy PIN or unavailable encryption key requires a reset;
                // never attempt to recover a PIN from its authentication hash.
            }
        }

        return response()->json([
            'pin' => $pin,
            'requires_pin' => $room->pin_hash !== null,
            'needs_reset' => $room->pin_hash !== null && $pin === null,
        ])->header('Cache-Control', 'private, no-store');
    }

    public function updatePin(Request $request, Room $room): JsonResponse
    {
        $this->assertModerator($request, $room);
        $data = $request->validate(['pin' => ['present', 'nullable', 'regex:/^[0-9]{6}$/']]);
        $room->update([
            'pin_hash' => $data['pin'] === null ? null : Hash::make($data['pin']),
            'pin_encrypted' => $data['pin'] === null ? null : Crypt::encryptString($data['pin']),
        ]);

        return $this->state($room, true);
    }

    public function uploadImage(Request $request, Room $room): JsonResponse
    {
        $this->assertHost($request, $room);
        $data = $request->validate([
            'kind' => ['required', Rule::in(['image', 'background'])],
            'file' => ['required', 'image', 'max:24576', 'dimensions:max_width=6000,max_height=6000'],
        ]);
        $kind = $data['kind'];
        $file = $request->file('file');
        $directory = Storage::disk('public')->path('rooms');
        File::ensureDirectoryExists($directory, 0775);
        $path = 'rooms/'.Str::uuid().'.'.($file->extension() ?: 'jpg');
        abort_unless(File::copy($file->getRealPath(), Storage::disk('public')->path($path)), 500, 'The room image could not be saved.');
        $column = $kind === 'image' ? 'image_path' : 'background_path';
        if ($room->{$column}) Storage::disk('public')->delete($room->{$column});
        $room->update([$column => $path]);
        return $this->state($room, true);
    }

    public function moderator(Request $request, Room $room, User $user): JsonResponse
    {
        $this->assertHost($request, $room);
        abort_if($user->id === $room->host_user_id, 422);
        $data = $request->validate(['moderator' => ['required', 'boolean']]);
        $member = RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id])->firstOrFail();
        $member->update(['role' => $data['moderator'] ? 'moderator' : 'member']);
        if (! $data['moderator']) $this->releaseReservations($room->id, $member->user_id);
        return $this->state($room, true);
    }

    public function close(Request $request, Room $room): JsonResponse
    {
        $this->assertHost($request, $room);
        $room->update(['closed_at' => now()]);

        return $this->state($room, true);
    }

    public function messages(Request $request, Room $room): JsonResponse
    {
        $this->assertMember($request, $room);
        $data = $request->validate(['after_id'=>['sometimes','integer','min:0']]);
        $messages = RoomMessage::where('room_id', $room->id)->where('id','>', $data['after_id'] ?? 0)->with(['user', 'room'])
            ->latest('id')->limit(100)->get()->reverse()->values();

        return response()->json(['messages' => RoomMessageResource::collection($messages)->resolve()]);
    }

    public function sendMessage(Request $request, Room $room, InAppNotifier $notifier): JsonResponse
    {
        $this->assertMember($request, $room);
        $data = $request->validate(['text' => ['required', 'string', 'max:500']]);
        $message = RoomMessage::create([
            'room_id' => $room->id,
            'user_id' => $request->user()->id,
            'body' => trim($data['text']),
        ])->load(['user', 'room']);
        $preview = mb_substr($message->body, 0, 120);
        $notified = [];
        $members = $room->members()->with('user')->get();
        foreach ($members as $member) {
            $recipient = $member->user;
            if ($recipient->id === $request->user()->id) continue;
            $mention = '/@'.preg_quote($recipient->name, '/').'(?![\pL\pN_])/iu';
            if (preg_match($mention, $message->body) !== 1) continue;
            $notifier->send($recipient, 'room_mention', $request->user(), [
                'room_id' => $room->public_id,
                'room_name' => $room->name,
                'preview' => $preview,
            ]);
            $notified[$recipient->id] = true;
        }
        if ($room->host_user_id !== $request->user()->id && !isset($notified[$room->host_user_id])) {
            $notifier->send($room->host, 'room_message', $request->user(), [
                'room_id' => $room->public_id,
                'room_name' => $room->name,
                'preview' => $preview,
            ]);
        }
        broadcast(new RoomMessageSent($message))->toOthers();

        return response()->json(['message' => (new RoomMessageResource($message))->resolve()], 201);
    }

    public function seatReaction(Request $request, Room $room): JsonResponse
    {
        $this->assertMember($request,$room);
        $data=$request->validate(['emoji'=>['required', Rule::in(['😂','❤️','👏','🔥','😎','😭','😮','👍'])]]);
        DB::transaction(function()use($request,$room,$data){
            Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertMember($request,$room);
            $seat=RoomSeat::where(['room_id'=>$room->id,'user_id'=>$request->user()->id])->first();
            abort_unless($seat,409,'Take a seat before sending a seat reaction.');
            \Illuminate\Support\Facades\Cache::put('seat-reaction:'.$room->id.':'.$seat->position,
                ['emoji'=>$data['emoji'],'user_id'=>$request->user()->public_id,'id'=>(string)\Illuminate\Support\Str::uuid()],now()->addSeconds(5));
        });
        return $this->state($room,true);
    }

    public function sendEffect(Request $request, Room $room): JsonResponse
    {
        $this->assertMember($request, $room);
        $data = $request->validate(['effect' => ['required', 'in:confetti,hearts,stars,fireworks,aurora,bubbles,comets,spotlight,petals']]);
        $emoji = [
            'confetti' => '🎉',
            'hearts' => '💖',
            'stars' => '✨',
            'fireworks' => '🎆',
            'aurora' => '🌌',
            'bubbles' => '🫧',
            'comets' => '☄️',
            'spotlight' => '🔦',
            'petals' => '🌸',
        ][$data['effect']];
        $message = RoomMessage::create([
            'room_id' => $room->id,
            'user_id' => $request->user()->id,
            'type' => 'effect',
            'body' => $emoji,
            'metadata' => ['id' => $data['effect'], 'emoji' => $emoji],
        ])->load(['user', 'room']);
        broadcast(new RoomMessageSent($message))->toOthers();

        return response()->json(['message' => (new RoomMessageResource($message))->resolve()], 201);
    }

    private function assertOpen(Room $room): void
    {
        abort_if($room->closed_at, 404);
    }

    private function assertMember(Request $request, Room $room): void
    {
        $this->assertOpen($room);
        abort_unless(RoomMember::where('room_id', $room->id)->where('user_id', $request->user()->id)->exists(), 403, 'Join the room first.');
    }

    private function assertHost(Request $request, Room $room): void
    {
        $this->assertOpen($room);
        abort_unless($room->host_user_id === $request->user()->id, 403, 'Only the room host can do that.');
    }

    private function assertModerator(Request $request, Room $room): void
    {
        $this->assertOpen($room);
        $allowed = $room->host_user_id === $request->user()->id || RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id, 'role' => 'moderator'])->exists();
        abort_unless($allowed, 403, 'Only the room host or a moderator can do that.');
    }

    private function state(Room $room, bool $broadcast = false): JsonResponse
    {
        if ($broadcast) {
            $room->increment('state_version');
        }
        $room = $room->fresh(['host', 'members.user', 'seats.user']);
        if ($broadcast) {
            rescue(function () use ($room) {
                broadcast(new RoomStateChanged($room))->toOthers();
            }, report: true);
        }

        return response()->json(['room' => (new RoomResource($room))->resolve()]);
    }
}
