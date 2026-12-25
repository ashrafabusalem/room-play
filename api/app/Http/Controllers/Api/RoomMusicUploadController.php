<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Jobs\ConvertRoomMusicVideo;
use App\Models\Room;
use App\Models\RoomBan;
use App\Models\RoomMember;
use App\Models\RoomMusicTrack;
use App\Models\RoomMusicUpload;
use App\Services\RoomPermissions;
use App\Services\VideoAudioConverter;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class RoomMusicUploadController extends Controller
{
    public function assertCanView(Request $request, Room $room): void
    {
        abort_if($room->closed_at, 404);
        abort_if(RoomBan::active()->where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403);
        abort_unless(RoomPermissions::manageGames($room, $request->user()) || RoomMember::where(['room_id' => $room->id, 'user_id' => $request->user()->id])->exists(), 403);
    }

    private function assertCanUpload(Request $request, Room $room): void
    {
        $this->assertCanView($request, $room);
        abort_unless(RoomPermissions::manageGames($room, $request->user()), 403);
    }

    public function index(Request $request, Room $room)
    {
        $this->assertCanUpload($request, $room);
        $uploads = RoomMusicUpload::where('room_id', $room->id)->where('created_at', '>=', now()->subDay())->with('track')->latest()->limit(20)->get();

        return response()->json(['uploads' => $uploads->map->payload()]);
    }

    public function store(Request $request, Room $room, VideoAudioConverter $converter)
    {
        $this->assertCanUpload($request, $room);
        $data = $request->validate(['title' => ['required', 'string', 'max:160'], 'artist' => ['nullable', 'string', 'max:160'],
            'file' => ['required', 'file', 'max:24576', 'extensions:mp3,m4a,aac,ogg,wav,mp4,mov,webm',
                'mimetypes:audio/mpeg,audio/mp3,audio/mp4,audio/x-m4a,audio/aac,audio/x-hx-aac-adts,audio/ogg,application/ogg,audio/wav,audio/x-wav,audio/vnd.wave,video/mp4,video/quicktime,video/webm']]);
        $file = $request->file('file');
        abort_if($file->getSize() < 1, 422, 'The file is empty.');
        $video = str_starts_with($file->getMimeType() ?? '', 'video/');
        abort_if($video && ! $converter->available(), 503, 'Video conversion is temporarily unavailable.');
        $id = (string) Str::uuid();
        $disk = $video ? 'local' : 'public';
        $path = null;
        try {
            $path = $file->store($video ? 'room-music-uploads/'.$id : 'room-music/rooms/'.$room->id, $disk);
            if (! is_string($path) || $path === '') {
                throw new \RuntimeException('Could not store music upload');
            }
            // OpenLiteSpeed rejects byte ranges in a file's modification second.
            // UUID music files are immutable, so publish with an older validator.
            if (! $video && ! touch(Storage::disk('public')->path($path), time() - 2)) {
                throw new \RuntimeException('Could not prepare music playback');
            }
            $upload = DB::transaction(function () use ($request, $room, $data, $path, $video, $id) {
                $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
                $this->assertCanUpload($request, $locked);
                $title = trim($data['title']);
                abort_if($title === '', 422);
                $artist = isset($data['artist']) ? trim($data['artist']) : null;
                $track = $video ? null : RoomMusicTrack::create(['room_id' => $locked->id, 'uploaded_by' => $request->user()->id, 'title_en' => $title, 'title_ar' => $title, 'artist' => $artist, 'file_path' => $path, 'is_active' => true]);
                $upload = RoomMusicUpload::create(['id' => $id, 'room_id' => $locked->id, 'uploaded_by' => $request->user()->id, 'title' => $title, 'artist' => $artist, 'source_path' => $video ? $path : null, 'status' => $video ? 'queued' : 'ready', 'track_id' => $track?->id]);
                if ($video) {
                    ConvertRoomMusicVideo::dispatch($id, $path)->afterCommit();
                }

                return $upload;
            });
        } catch (\Throwable $error) {
            if ($path) {
                Storage::disk($disk)->delete($path);
            }
            RoomMusicUpload::whereKey($id)->where('status', 'queued')->update(['status' => 'failed', 'error_code' => 'conversion_failed', 'source_path' => null]);
            throw $error;
        }

        return response()->json(['upload' => $upload->load('track')->payload()],$video ? 202 : 201);
    }
}
