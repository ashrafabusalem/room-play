<?php

namespace App\Http\Controllers\Api;

use App\Events\RoomMusicChanged;
use App\Events\RoomStateChanged;
use App\Http\Controllers\Controller;
use App\Http\Resources\RoomResource;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\RoomMusicTrack;
use App\Services\RoomPermissions;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class RoomMusicController extends Controller
{
    public function snapshot(Request $request, Room $room): JsonResponse
    {
        abort_if($room->closed_at, 404);
        abort_unless(RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403);

        return response()->json(['music' => (new RoomResource($room))->musicPayload(),
            'music_revision' => (int) $room->music_revision]);
    }

    public function tracks(Request $request): JsonResponse
    {
        $data = $request->validate(['room_id' => ['nullable', 'string', 'size:6']]);
        $room = isset($data['room_id']) ? Room::where('public_id', $data['room_id'])->firstOrFail() : null;
        if ($room) {
            app(RoomMusicUploadController::class)->assertCanView($request, $room);
        }

        return response()->json(['tracks' => RoomMusicTrack::where('is_active', true)
            ->where(fn ($q) => $q->whereNull('room_id')->when($room, fn ($q) => $q->orWhere('room_id', $room->id)))
            ->orderBy('sort_order')->orderBy('id')->get()->map->payload()]);
    }

    public function start(Request $request, Room $room): JsonResponse
    {
        $this->assertHost($request, $room);
        $data = $request->validate([
            'source' => ['required', Rule::in(['library', 'youtube'])],
            'track_id' => ['required_if:source,library', 'nullable', 'integer',
                Rule::exists('room_music_tracks', 'id')->where('is_active', true)->where(fn ($q) => $q->whereNull('room_id')->orWhere('room_id', $room->id))],
            'youtube_url' => ['required_if:source,youtube', 'nullable', 'string', 'max:2048'],
        ]);
        $videoId = ($data['source'] === 'youtube')
            ? $this->youtubeId($data['youtube_url']) : null;
        if ($data['source'] === 'youtube' && $videoId === null) {
            throw ValidationException::withMessages(['youtube_url' => 'Enter a valid YouTube video link.']);
        }

        DB::transaction(function () use ($request, $room, $data, $videoId) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertHost($request, $locked);
            abort_if($locked->closed_at, 404);
            $locked->update([
                'music_source' => $data['source'],
                'music_track_id' => $data['source'] === 'library' ? $data['track_id'] : null,
                'music_video_id' => $videoId,
                'music_playing' => true,
                'music_position_ms' => 0,
                'music_revision' => $locked->music_revision + 1,
                'state_version' => $locked->state_version + 1,
                'music_changed_at' => now(),
            ]);
        });

        return $this->state($room);
    }

    public function control(Request $request, Room $room): JsonResponse
    {
        $this->assertHost($request, $room);
        $data = $request->validate([
            'action' => ['required', Rule::in(['pause', 'resume', 'seek', 'stop'])],
            'position_ms' => ['required_if:action,seek', 'nullable', 'integer', 'min:0', 'max:86400000'],
            'expected_revision' => ['sometimes', 'integer', 'min:0'],
        ]);
        DB::transaction(function () use ($request, $room, $data) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->assertHost($request, $locked);
            abort_if($locked->closed_at, 404);
            abort_unless($locked->music_source, 409, 'No music is playing.');
            abort_if(isset($data['expected_revision']) && (int) $data['expected_revision'] !== (int) $locked->music_revision, 409, 'Playback has changed. Refresh before controlling it.');
            $now = now();
            $position = $locked->music_position_ms;
            if ($locked->music_playing && $locked->music_changed_at) {
                $position += max(0, $locked->music_changed_at->diffInMilliseconds($now, false));
            }
            switch ($data['action']) {
                case 'pause':
                    $locked->update(['music_playing' => false, 'music_position_ms' => $data['position_ms'] ?? $position,
                        'music_changed_at' => $now]);
                    break;
                case 'resume':
                    $locked->update(['music_playing' => true, 'music_position_ms' => $position,
                        'music_changed_at' => $now]);
                    break;
                case 'seek':
                    $locked->update(['music_position_ms' => $data['position_ms'],
                        'music_changed_at' => $now]);
                    break;
                case 'stop':
                    $locked->update(['music_source' => null, 'music_track_id' => null,
                        'music_video_id' => null, 'music_playing' => false,
                        'music_position_ms' => 0, 'music_changed_at' => null]);
                    break;
            }
            $locked->increment('music_revision');
            $locked->increment('state_version');
        });

        return $this->state($room);
    }

    private function assertHost(Request $request, Room $room): void
    {
        abort_if($room->closed_at, 404);
        abort_unless(RoomPermissions::manageGames($room, $request->user()), 403,
            'Only a room manager can control music.');
    }

    private function state(Room $room): JsonResponse
    {
        $room = $room->fresh(['host', 'members.user', 'seats.user', 'musicTrack']);
        rescue(fn () => event(new RoomMusicChanged($room)), report: true);
        rescue(fn () => event(new RoomStateChanged($room)), report: true);

        return response()->json(['room' => (new RoomResource($room))->resolve()]);
    }

    private function youtubeId(string $url): ?string
    {
        $parts = parse_url($url);
        if ($parts === false || ($parts['scheme'] ?? null) !== 'https' ||
            isset($parts['user']) || isset($parts['pass']) || isset($parts['port'])) {
            return null;
        }
        $host = strtolower($parts['host'] ?? '');
        $path = trim($parts['path'] ?? '', '/');
        if ($host === 'youtu.be') {
            $id = $path;
        } elseif (in_array($host, ['youtube.com', 'www.youtube.com', 'm.youtube.com', 'music.youtube.com'], true)) {
            if ($path === 'watch') {
                parse_str($parts['query'] ?? '', $query);
                $id = $query['v'] ?? '';
            } elseif (preg_match('~^(?:shorts|embed|live)/([^/]+)$~', $path, $matches)) {
                $id = $matches[1];
            } else {
                return null;
            }
        } else {
            return null;
        }

        return is_string($id) && preg_match('/^[A-Za-z0-9_-]{11}$/', $id) ? $id : null;
    }
}
