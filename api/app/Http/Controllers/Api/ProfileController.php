<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\FriendRequest;
use App\Models\BoardGameSession;
use App\Models\Moment;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\ProfileRelationship;
use App\Models\User;
use App\Models\UserReport;
use App\Services\InAppNotifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\File;
use Illuminate\Validation\Rule;
use RuntimeException;
use App\Support\CountryCodes;

class ProfileController extends Controller
{
    public function suggestions(Request $request): JsonResponse
    {
        return $this->suggestPeople($request, false);
    }

    public function people(Request $request): JsonResponse
    {
        return $this->suggestPeople($request, true);
    }

    private function suggestPeople(Request $request, bool $includeOutsideRooms): JsonResponse
    {
        $viewer = $request->user();
        $blockedIds = DB::table('user_blocks')
            ->where('blocker_id', $viewer->id)->select('blocked_id');
        $blockingIds = DB::table('user_blocks')
            ->where('blocked_id', $viewer->id)->select('blocker_id');
        $existingConnections = DB::table('friend_requests')->whereIn('status', ['accepted', 'pending'])
            ->where(fn ($query) => $query->where('requester_id', $viewer->id)
                ->orWhere('addressee_id', $viewer->id))->get()
            ->map(fn ($row) => $row->requester_id === $viewer->id
                ? $row->addressee_id : $row->requester_id);

        $members = RoomMember::query()->with(['user', 'room'])
            ->where('user_id', '!=', $viewer->id)
            ->where('last_seen_at', '>=', now()->subSeconds(90))
            ->whereNotIn('user_id', $blockedIds)
            ->whereNotIn('user_id', $blockingIds)
            ->when($existingConnections->isNotEmpty(), fn ($query) => $query->whereNotIn('user_id', $existingConnections))
            ->whereHas('user', fn ($query) => $query->whereNull('blocked_at')->where('show_online_status', true))
            ->whereHas('room', fn ($query) => $query->whereNull('closed_at')->where('is_locked', false))
            ->orderByDesc('last_seen_at')->limit(30)->get()
            ->unique('user_id')->take(6);

        $activePeople = $members->map(fn (RoomMember $member) => [
            'id' => $member->user->public_id,
            'name' => $member->user->name,
            'level' => $member->user->level,
            'avatar_url' => $member->user->avatarUrl(),
            'avatar_frame' => $member->user->avatarFrame(),
            'country_code' => $member->user->country_code,
            'room_id' => $member->room->public_id,
            'room_name' => $member->room->name,
        ]);

        if (!$includeOutsideRooms) {
            return response()->json(['users' => $activePeople->values()]);
        }

        $otherPeople = User::query()->whereKeyNot($viewer->id)
            ->whereNull('blocked_at')
            ->whereNotIn('id', $blockedIds)
            ->whereNotIn('id', $blockingIds)
            ->when($existingConnections->isNotEmpty(), fn ($query) => $query->whereNotIn('id', $existingConnections))
            ->when($members->isNotEmpty(), fn ($query) => $query->whereNotIn('id', $members->pluck('user_id')))
            ->latest('id')->limit(20 - $members->count())->get()
            ->map(fn (User $user) => [
                'id' => $user->public_id,
                'name' => $user->name,
                'level' => $user->level,
                'avatar_url' => $user->avatarUrl(),
                'avatar_frame' => $user->avatarFrame(),
                'country_code' => $user->country_code,
                'room_id' => null,
                'room_name' => null,
            ]);

        return response()->json(['users' => $activePeople->concat($otherPeople)->values()]);
    }

    public function show(Request $request, User $user): JsonResponse
    {
        $viewer = $request->user();
        abort_if($user->blocked_at || $user->trashed(), 404);

        // Lightweight in-room previews must not appear in profile visitors.
        if (!$request->boolean('preview') && !$viewer->is($user) && !$this->blockedEitherWay($viewer, $user)) {
            DB::table('profile_visits')->updateOrInsert(
                ['owner_id' => $user->id, 'visitor_id' => $viewer->id],
                ['viewed_at' => now()],
            );
        }

        return response()->json(['profile' => $this->profile($user, $viewer)]);
    }

    public function visitors(Request $request): JsonResponse
    {
        $owner = $request->user();
        $blocked = DB::table('user_blocks')->where('blocker_id', $owner->id)->select('blocked_id');
        $blockedBy = DB::table('user_blocks')->where('blocked_id', $owner->id)->select('blocker_id');
        $rows = DB::table('profile_visits')->join('users', 'users.id', '=', 'profile_visits.visitor_id')
            ->where('profile_visits.owner_id', $owner->id)
            ->whereNull('users.deleted_at')->whereNull('users.blocked_at')
            ->whereNotIn('users.id', $blocked)->whereNotIn('users.id', $blockedBy)
            ->orderByDesc('profile_visits.viewed_at')->limit(50)
            ->get(['users.id', 'users.public_id', 'users.name', 'users.avatar_path', 'profile_visits.viewed_at']);
        $users = User::whereIn('id', $rows->pluck('id'))->get()->keyBy('id');

        return response()->json(['visitors' => $rows->map(fn ($row) => [
            'id' => $row->public_id, 'name' => $row->name,
            'avatar_url' => $users[$row->id]->avatarUrl(),
            'viewed_at' => \Carbon\Carbon::parse($row->viewed_at, 'UTC')->toIso8601String(),
        ])->values()]);
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'min:2', 'max:80'],
            'bio' => ['nullable', 'string', 'max:240'],
            'show_online_status' => ['sometimes', 'boolean'],
            'dm_privacy' => ['sometimes', Rule::in(['everyone', 'followers', 'nobody'])],
            'room_country_code' => ['sometimes', Rule::in(CountryCodes::all())],
            'avatar' => ['sometimes', 'nullable', 'image', 'max:24576', 'dimensions:max_width=6000,max_height=6000'],
        ]);
        $user = $request->user();
        if ($request->hasFile('avatar')) {
            $data['avatar_path'] = $this->storeAvatar($request->file('avatar'));
        }
        unset($data['avatar']);
        $user->forceFill($data)->save();

        return response()->json(['user' => new UserResource($user->refresh())]);
    }

    public function avatar(Request $request): JsonResponse
    {
        $request->validate(['avatar' => ['required', 'image', 'max:24576', 'dimensions:max_width=6000,max_height=6000']]);
        $user = $request->user();
        $oldPath = $user->avatar_path;
        $user->forceFill([
            'avatar_path' => $this->storeAvatar($request->file('avatar')),
        ])->save();
        if ($oldPath) {
            Storage::disk('public')->delete($oldPath);
        }

        return response()->json(['user' => new UserResource($user->refresh())]);
    }

    public function banner(Request $request): JsonResponse
    {
        $request->validate(['banner' => ['required', 'image', 'max:24576', 'dimensions:max_width=6000,max_height=6000']]);
        $user = $request->user();
        $oldPath = $user->banner_path;
        $user->forceFill([
            'banner_path' => $this->storeProfileImage($request->file('banner'), 'banners'),
        ])->save();
        if ($oldPath) {
            Storage::disk('public')->delete($oldPath);
        }

        return response()->json(['user' => new UserResource($user->refresh())]);
    }

    private function storeAvatar(UploadedFile $avatar): string
    {
        return $this->storeProfileImage($avatar, 'avatars');
    }

    private function storeProfileImage(UploadedFile $image, string $folder): string
    {
        $extension = $image->extension() ?: 'jpg';
        $filename = Str::uuid().'.'.$extension;
        $directory = Storage::disk('public')->path($folder);
        File::ensureDirectoryExists($directory, 0775);
        $destination = $directory.DIRECTORY_SEPARATOR.$filename;
        $source = $image->getRealPath();
        if (! $source || ! File::copy($source, $destination)) {
            throw new RuntimeException('The profile photo could not be copied from temporary storage.');
        }
        if (! File::exists($destination) || File::size($destination) !== $image->getSize()) {
            File::delete($destination);
            throw new RuntimeException('The stored profile photo failed verification.');
        }

        return $folder.'/'.$filename;
    }

    public function follow(Request $request, User $user): JsonResponse
    {
        $viewer = $request->user();
        abort_if($viewer->is($user), 422, 'You cannot follow yourself.');
        abort_if($this->blockedEitherWay($viewer, $user), 403, 'This profile is unavailable.');
        $changes = $viewer->following()->syncWithoutDetaching([$user->id]);
        if ($changes['attached']) {
            app(InAppNotifier::class)->send($user, 'new_follower', $viewer, ['user_id' => $viewer->public_id]);
        }

        return response()->json(['profile' => $this->profile($user, $viewer)]);
    }

    public function unfollow(Request $request, User $user): JsonResponse
    {
        $request->user()->following()->detach($user->id);

        return response()->json(['profile' => $this->profile($user, $request->user())]);
    }

    public function block(Request $request, User $user): JsonResponse
    {
        $viewer = $request->user();
        abort_if($viewer->is($user), 422, 'You cannot block yourself.');
        DB::transaction(function () use ($viewer, $user) {
            $viewer->blockedUsers()->syncWithoutDetaching([$user->id]);
            DB::table('user_follows')->where(fn ($q) => $q
                ->where(['follower_id' => $viewer->id, 'followed_id' => $user->id])
                ->orWhere(['follower_id' => $user->id, 'followed_id' => $viewer->id]))->delete();
            DB::table('friend_requests')->where(fn ($q) => $q
                ->where(['requester_id' => $viewer->id, 'addressee_id' => $user->id])
                ->orWhere(['requester_id' => $user->id, 'addressee_id' => $viewer->id]))->delete();
            ProfileRelationship::where('user_low_id', min($viewer->id, $user->id))
                ->where('user_high_id', max($viewer->id, $user->id))
                ->whereIn('status', ['pending', 'accepted'])
                ->update(['status' => 'ended', 'pending_type' => null,
                    'change_requested_by_id' => null, 'ended_at' => now(), 'updated_at' => now()]);
        });

        return response()->json(['message' => 'User blocked.']);
    }

    public function unblock(Request $request, User $user): JsonResponse
    {
        $request->user()->blockedUsers()->detach($user->id);

        return response()->json(['message' => 'User unblocked.']);
    }

    public function blocked(Request $request): JsonResponse
    {
        $users = $request->user()->blockedUsers()->latest('user_blocks.created_at')->get();

        return response()->json(['users' => $users->map(fn (User $user) => [
            'id' => $user->public_id,
            'name' => $user->name,
            'avatar_url' => $user->avatarUrl(),
            'avatar_frame' => $user->avatarFrame(),
        ])->values()]);
    }

    public function report(Request $request, User $user): JsonResponse
    {
        abort_if($request->user()->is($user), 422, 'You cannot report yourself.');
        $data = $request->validate([
            'reason' => ['required', Rule::in(['harassment', 'spam', 'impersonation', 'inappropriate', 'other'])],
            'details' => ['nullable', 'string', 'max:1000'],
        ]);
        UserReport::create([...$data, 'reporter_id' => $request->user()->id, 'reported_id' => $user->id]);

        return response()->json(['message' => 'Report submitted.'], 201);
    }

    private function profile(User $user, User $viewer): array
    {
        $friendship = FriendRequest::where(fn ($q) => $q
            ->where(['requester_id' => $viewer->id, 'addressee_id' => $user->id])
            ->orWhere(['requester_id' => $user->id, 'addressee_id' => $viewer->id]))->first();

        $isFriend = $friendship?->status === 'accepted' && !$this->blockedEitherWay($viewer, $user);
        $game = $isFriend && $user->show_online_status ? BoardGameSession::query()->where('status', 'active')
            ->whereJsonContains('players', $user->id)
            ->whereHas('room', fn ($q) => $q->whereNull('closed_at'))
            ->with('room')->latest('id')->first() : null;
        $canViewDetails = !$this->blockedEitherWay($viewer, $user);
        $rooms = $canViewDetails ? Room::query()->whereNull('closed_at')
            ->where(fn ($query) => $query->where('host_user_id', $user->id)
                ->orWhereHas('groupMembers', fn ($members) => $members->where('user_id', $user->id)))
            ->latest()->limit(6)->get() : collect();
        $gameStats = $canViewDetails ? BoardGameSession::query()
            ->where('status', 'finished')->whereJsonContains('played_user_ids', $user->id)
            ->selectRaw('game, count(*) as matches_played')->groupBy('game')->get() : collect();
        $gifts = $canViewDetails ? DB::table('room_gifts')->join('gifts', 'gifts.id', '=', 'room_gifts.gift_id')
            ->where('room_gifts.recipient_id', $user->id)
            ->selectRaw('gifts.id, gifts.name_en, gifts.name_ar, gifts.emoji, count(*) as received_count')
            ->groupBy('gifts.id', 'gifts.name_en', 'gifts.name_ar', 'gifts.emoji')
            ->orderByDesc('received_count')->limit(12)->get() : collect();
        $relationships = $canViewDetails ? ProfileRelationship::query()
            ->where(fn ($query) => $query->where('user_low_id', $user->id)
                ->orWhere('user_high_id', $user->id))
            ->where(fn ($query) => $query->where('status', 'accepted')
                ->orWhere(fn ($pending) => $pending->where('status', 'pending')
                    ->when(!$viewer->is($user), fn ($pair) => $pair
                        ->where('user_low_id', min($user->id, $viewer->id))
                        ->where('user_high_id', max($user->id, $viewer->id)))))
            ->with(['lowerUser', 'higherUser'])->latest()->limit(20)->get()
            ->filter(function (ProfileRelationship $relationship) use ($user, $viewer) {
                $partner = $relationship->partner($user);
                return $partner && !$partner->blocked_at && !$partner->trashed()
                    && !$this->blockedEitherWay($viewer, $partner);
            }) : collect();

        return [
            'id' => $user->public_id, 'name' => $user->name, 'level' => $user->level,
            'bio' => $user->bio, 'avatar_url' => $user->avatarUrl(), 'avatar_frame' => $user->avatarFrame(), 'banner_url' => $user->bannerUrl(),
            'country_code' => $user->country_code,
            'joined_at' => $user->created_at?->toIso8601String(),
            'followers_count' => $user->followers()->whereNull('users.blocked_at')->count(),
            'following_count' => $user->following()->whereNull('users.blocked_at')->count(),
            'friends_count' => FriendRequest::where('status', 'accepted')
                ->where(fn ($q) => $q->where('requester_id', $user->id)->orWhere('addressee_id', $user->id))
                ->whereHas('requester', fn ($q) => $q->whereNull('blocked_at'))
                ->whereHas('addressee', fn ($q) => $q->whereNull('blocked_at'))->count(),
            'is_me' => $viewer->is($user),
            'is_online' => $user->isVisiblyOnline() && !$this->blockedEitherWay($viewer, $user),
            'show_online_status' => $viewer->is($user) ? $user->show_online_status : null,
            'is_following' => $viewer->following()->whereKey($user->id)->exists(),
            'is_blocked' => $viewer->blockedUsers()->whereKey($user->id)->exists(),
            'blocked_by' => $user->blockedUsers()->whereKey($viewer->id)->exists(),
            'dm_privacy' => $viewer->is($user) ? $user->dm_privacy : null,
            'friendship_status' => $friendship?->status,
            'friend_request_direction' => $friendship?->status === 'pending'
                ? ($friendship->requester_id === $viewer->id ? 'sent' : 'received') : null,
            'coin_balance' => $viewer->is($user) ? ($user->wallet?->balance ?? 0) : null,
            'active_game' => $game ? [
                'room_id' => $game->room->public_id,
                'game' => $game->game,
            ] : null,
            'rooms' => $rooms->map(fn (Room $room) => [
                'id' => $room->public_id, 'name' => $room->name,
                'image_url' => $room->imageUrl(),
            ])->values(),
            'game_stats' => $gameStats->map(fn ($row) => [
                'game' => $row->game, 'matches_played' => (int) $row->matches_played,
            ])->values(),
            'gifts' => $gifts->map(fn ($row) => [
                'id' => (int) $row->id, 'name_en' => $row->name_en,
                'name_ar' => $row->name_ar, 'emoji' => $row->emoji,
                'received_count' => (int) $row->received_count,
            ])->values(),
            'moments_count' => $canViewDetails ? Moment::query()->where('user_id', $user->id)
                ->whereNull('hidden_at')->count() : 0,
            'relationships' => $relationships->map(function (ProfileRelationship $relationship) use ($user, $viewer) {
                $partner = $relationship->partner($user);
                $viewerIsParticipant = $viewer->is($user) || $viewer->is($partner);
                return [
                    'id' => $relationship->id, 'type' => $relationship->type,
                    'status' => $relationship->status,
                    'pending_type' => $viewerIsParticipant ? $relationship->pending_type : null,
                    'requested_by_me' => $relationship->requested_by_id === $viewer->id,
                    'change_requested_by_me' => $relationship->change_requested_by_id === $viewer->id,
                    'partner' => ['id' => $partner->public_id, 'name' => $partner->name,
                        'level' => $partner->level, 'avatar_url' => $partner->avatarUrl(),
                        'avatar_frame' => $partner->avatarFrame()],
                ];
            })->values(),
        ];
    }

    private function blockedEitherWay(User $one, User $two): bool
    {
        return DB::table('user_blocks')->where(fn ($q) => $q
            ->where(['blocker_id' => $one->id, 'blocked_id' => $two->id])
            ->orWhere(['blocker_id' => $two->id, 'blocked_id' => $one->id]))->exists();
    }
}
