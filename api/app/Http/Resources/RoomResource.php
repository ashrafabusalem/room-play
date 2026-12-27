<?php

namespace App\Http\Resources;

use App\Models\Room;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\DB;

/** @mixin Room */
class RoomResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $this->loadMissing(['host.wallet', 'members.user.wallet', 'seats.user.wallet', 'seats.reservedFor']);
        $activeMembers = $this->members->filter(fn ($member) =>
            $member->last_seen_at === null || $member->last_seen_at->gte(now()->subSeconds(90)));
        $courtroom = null;
        if ($this->room_type === 'courtroom') {
            $courtroom = [];
            $people = \App\Models\User::whereIn('id', array_filter($this->courtroom_roles ?? []))->get()->keyBy('id');
            foreach (Room::COURTROOM_ROLES as $role) {
                $person = $people->get($this->courtroom_roles[$role] ?? null);
                $courtroom[$role] = $person ? $this->user($person, 'member', $request->user()?->id) : null;
            }
        }

        return [
            'id' => $this->public_id,
            'name' => $this->name,
            'description' => $this->description,
            'image_url' => $this->imageUrl(),
            'background_url' => $this->backgroundUrl(),
            'language' => $this->language,
            'tag' => $this->tag,
            'room_type' => $this->room_type ?? 'normal',
            'level' => $this->levelPayload(),
            'courtroom' => $courtroom,
            'wedding' => $this->room_type === 'wedding' ? [
                'groom' => $this->weddingGroom ? $this->user($this->weddingGroom, 'member') : null,
                'bride' => $this->weddingBride ? $this->user($this->weddingBride, 'member') : null,
            ] : null,
            'country_code' => $this->country_code,
            'member_count' => $activeMembers->count(),
            'group_member_count' => $this->group_members_count ?? $this->groupMembers()->count(),
            'group_capacity' => 1000,
            'is_group_member' => $request->user()
                ? $this->groupMembers()->where('user_id', $request->user()->id)->exists()
                : false,
            'group_join_request_status' => $request->user()
                ? DB::table('room_group_join_requests')->where('room_id', $this->id)
                    ->where('user_id', $request->user()->id)->value('status')
                : null,
            'group_join_request_pending' => $request->user()
                ? DB::table('room_group_join_requests')->where('room_id', $this->id)
                    ->where('user_id', $request->user()->id)->where('status', 'pending')->exists()
                : false,
            'group_invitation_pending' => $request->user()
                ? DB::table('room_group_join_requests')->where('room_id', $this->id)
                    ->where('user_id', $request->user()->id)->where('status', 'invited')->exists()
                : false,
            'group_join_request_count' => $request->user() && (
                $this->host_user_id === $request->user()->id ||
                $this->members->contains(fn ($member) => $member->user_id === $request->user()->id && $member->role === 'moderator')
            ) ? DB::table('room_group_join_requests')->where('room_id', $this->id)
                ->where('status', 'pending')->count() : 0,
            'is_live' => $this->members->contains(fn ($member) => $member->last_seen_at?->gte(now()->subSeconds(90))),
            'max_members' => $this->max_members,
            'seat_count' => (int) $this->seat_count,
            'is_locked' => $this->is_locked,
            'requires_pin' => $this->pin_hash !== null,
            'is_closed' => $this->closed_at !== null,
            'music' => $this->musicPayload(),
            'music_revision' => (int)$this->music_revision,
            'is_featured' => $this->is_featured,
            'state_version' => (int) $this->state_version,
'host' => $this->user($this->host, true, $request->user()?->id),
            'members' => $activeMembers->map(fn ($member) => $this->user(
                $member->user, $member->role, $request->user()?->id,
                (bool) $this->seats->firstWhere('user_id', $member->user_id)?->mic_locked
            ) + [
                'entrance_style' => $member->entrance_style ?? 'nova',
                'entrance_id' => $member->entrance_id,
            ])->values(),
            'seats' => $this->seats->map(fn ($seat) => [
                'position' => $seat->position,
                'is_locked' => $seat->is_locked,
                'reserved_for' => $seat->reservedFor ? ['id' => $seat->reservedFor->public_id, 'name' => $seat->reservedFor->name] : null,
                'mic_muted' => $seat->mic_muted,
                'mic_locked' => (bool) $seat->mic_locked,
                'reaction' => $seat->user && (($reaction = \Illuminate\Support\Facades\Cache::get('seat-reaction:'.$this->id.':'.$seat->position))['user_id'] ?? null) === $seat->user->public_id ? $reaction : null,
                'user' => $seat->user && $activeMembers->contains('user_id', $seat->user_id)
                    ? $this->user($seat->user, $seat->user_id === $this->host_user_id ? 'host' : ($this->members->firstWhere('user_id', $seat->user_id)?->role ?? 'member'), $request->user()?->id, (bool) $seat->mic_locked) : null,
            ])->values(),
        ];
    }

    public function musicPayload(): ?array
    {
        return $this->music_source ? [
            'source'=>$this->music_source,
            'track'=>$this->music_source === 'library' ? $this->musicTrack?->payload() : null,
            'youtube_id'=>$this->music_source === 'youtube' ? $this->music_video_id : null,
            'playing'=>(bool)$this->music_playing, 'position_ms'=>(int)$this->music_position_ms,
            'revision'=>(int)$this->music_revision,
            'changed_at_ms'=>$this->music_changed_at?->getTimestampMs(),
            'server_time_ms'=>now()->getTimestampMs(),
        ] : null;
    }

    private function user($user, string|bool $role, ?int $viewerId = null, bool $micLocked = false): array
    {
        $isHost = $role === true || $role === 'host';
        $payload = ['id' => $user->public_id, 'name' => $user->name, 'level' => $user->level, 'avatar_url' => $user->avatarUrl(), 'avatar_frame' => $user->avatarFrame(), 'is_host' => $isHost, 'is_online' => $user->isVisiblyOnline(), 'is_moderator' => $role === 'moderator', 'mic_locked' => $micLocked];
        if ($viewerId === $user->id) $payload['coins'] = $user->wallet?->balance ?? 0;
        return $payload;
    }
}
