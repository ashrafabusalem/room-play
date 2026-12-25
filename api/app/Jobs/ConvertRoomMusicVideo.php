<?php

namespace App\Jobs;

use App\Models\Room;
use App\Models\RoomMusicTrack;
use App\Models\RoomMusicUpload;
use App\Models\User;
use App\Services\MusicConversionException;
use App\Services\RoomPermissions;
use App\Services\VideoAudioConverter;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Http\File;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class ConvertRoomMusicVideo implements ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public int $timeout = 120;

    public bool $failOnTimeout = true;

    public function __construct(public string $uploadId, public string $sourcePath)
    {
        $this->onConnection('media')->onQueue('room-media');
    }

    public function handle(VideoAudioConverter $converter): void
    {
        $upload = RoomMusicUpload::find($this->uploadId);
        if (! $upload) {
            Storage::disk('local')->delete($this->sourcePath);

            return;
        }
        if ($upload->status !== 'queued') {
            return;
        }
        $output = 'room-music-uploads/'.$upload->id.'/converted.mp3';
        $publicPath = null;
        try {
            $upload->update(['status' => 'processing']);
            $user = User::find($upload->uploaded_by);
            $room = Room::find($upload->room_id);
            if (! $user || $user->blocked_at || ! $room || ! RoomPermissions::manageGames($room, $user)) {
                throw new MusicConversionException('access_changed');
            }
            $converter->convert(Storage::disk('local')->path($this->sourcePath), Storage::disk('local')->path($output));
            $publicPath = Storage::disk('public')->putFileAs('room-music/rooms/'.$room->id, new File(Storage::disk('local')->path($output)), $upload->id.'.mp3');
            if (! is_string($publicPath) || $publicPath === '') {
                throw new MusicConversionException('conversion_failed');
            }
            // Allow immediate byte-range playback on OpenLiteSpeed.
            if (! touch(Storage::disk('public')->path($publicPath), time() - 2)) {
                throw new MusicConversionException('conversion_failed');
            }
            DB::transaction(function () use ($upload, $user, $room, $publicPath) {
                $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
                $freshUser = $user->fresh();
                if (! $freshUser || $freshUser->blocked_at || ! RoomPermissions::manageGames($locked, $freshUser)) {
                    throw new MusicConversionException('access_changed');
                }
                $track = RoomMusicTrack::create(['room_id' => $locked->id, 'uploaded_by' => $user->id, 'title_en' => $upload->title, 'title_ar' => $upload->title, 'artist' => $upload->artist, 'file_path' => $publicPath, 'is_active' => true]);
                $upload->update(['track_id' => $track->id, 'source_path' => null, 'status' => 'ready', 'error_code' => null]);
            });
        } catch (\Throwable $error) {
            if ($publicPath) {
                Storage::disk('public')->delete($publicPath);
            }
            $upload->update(['status' => 'failed', 'source_path' => null, 'error_code' => $error instanceof MusicConversionException ? $error->reason : 'conversion_failed']);
            report($error);
        } finally {
            Storage::disk('local')->delete([$this->sourcePath, $output]);
            Storage::disk('local')->deleteDirectory('room-music-uploads/'.$upload->id);
        }
    }

    public function failed(?\Throwable $error): void
    {
        $upload = RoomMusicUpload::find($this->uploadId);
        if ($upload && in_array($upload->status, ['queued', 'processing'], true)) {
            $upload->update(['status' => 'failed', 'error_code' => 'conversion_failed', 'source_path' => null]);
            Storage::disk('local')->deleteDirectory('room-music-uploads/'.$upload->id);
            Storage::disk('public')->delete('room-music/rooms/'.$upload->room_id.'/'.$upload->id.'.mp3');
        }
    }
}
