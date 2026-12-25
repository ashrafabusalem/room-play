<?php

namespace Tests\Feature;

use App\Events\RoomMusicChanged;
use App\Events\RoomStateChanged;
use App\Jobs\ConvertRoomMusicVideo;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\RoomMusicTrack;
use App\Models\RoomMusicUpload;
use App\Models\User;
use App\Services\MusicConversionException;
use App\Services\VideoAudioConverter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class RoomMusicUploadTest extends TestCase
{
    use RefreshDatabase;

    private function fixture(): array
    {
        Storage::fake('public');
        Storage::fake('local');
        Queue::fake();
        Event::fake([RoomMusicChanged::class, RoomStateChanged::class]);
        [$owner,$moderator,$guest,$outside] = User::factory()->count(4)->create()->all();
        $room = Room::create(['name' => 'Uploads', 'host_user_id' => $owner->id, 'music_revision' => 7]);
        foreach ([[$owner, 'host'], [$moderator, 'moderator'], [$guest, 'member']] as [$user,$role]) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id, 'role' => $role, 'last_seen_at' => now()]);
        }

        return [$room, $owner, $moderator, $guest, $outside, "/api/rooms/{$room->public_id}"];
    }

    private function video(Room $room, User $user, string $path): RoomMusicUpload
    {
        $this->mock(VideoAudioConverter::class)->shouldReceive('available')->andReturn(true);
        $id = $this->actingAs($user)->postJson($path.'/music-uploads', ['title' => 'Original clip', 'file' => UploadedFile::fake()->create('clip.mp4', 100, 'video/mp4')])->assertStatus(202)->assertJsonPath('upload.status', 'queued')->assertJsonMissingPath('upload.source_path')->json('upload.id');

        return RoomMusicUpload::findOrFail($id);
    }

    public function test_owner_and_moderator_upload_audio_to_room_playlist_without_changing_playback(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        $current = RoomMusicTrack::create(['title_en' => 'Playing', 'title_ar' => 'حالي', 'file_path' => 'current.mp3']);
        $room->update(['music_source' => 'library', 'music_track_id' => $current->id, 'music_playing' => true]);
        foreach ([$owner, $mod] as $user) {
            $json = $this->actingAs($user)->postJson($path.'/music-uploads', ['title' => 'My song', 'artist' => 'My artist', 'file' => UploadedFile::fake()->create('song.mp3', 100, 'audio/mpeg')])->assertCreated()->assertJsonPath('upload.status', 'ready')->assertJsonPath('upload.track.title_ar', 'My song')->json('upload');
            $track = RoomMusicTrack::findOrFail($json['track']['id']);
            Storage::disk('public')->assertExists($track->file_path);
            $this->assertSame($room->id, $track->room_id);
            $this->assertSame($user->id, $track->uploaded_by);
        }
        Queue::assertNothingPushed();
        Event::assertNotDispatched(RoomMusicChanged::class);
        $this->assertSame(7, (int) $room->fresh()->music_revision);
        $this->assertSame($current->id, $room->fresh()->music_track_id);
        $this->assertTrue($room->fresh()->music_playing);
        $this->actingAs($guest)->postJson($path.'/music-uploads', ['title' => 'No', 'file' => UploadedFile::fake()->create('song.mp3', 1, 'audio/mpeg')])->assertForbidden();
        $this->actingAs($outside)->getJson($path.'/music-uploads')->assertForbidden();
    }

    public function test_room_tracks_are_scoped_and_cannot_be_started_from_another_room(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        $global = RoomMusicTrack::create(['title_en' => 'Global', 'title_ar' => 'عام', 'file_path' => 'global.mp3']);
        $mine = RoomMusicTrack::create(['room_id' => $room->id, 'title_en' => 'Local', 'title_ar' => 'محلي', 'file_path' => 'local.mp3']);
        $other = Room::create(['name' => 'Other', 'host_user_id' => $outside->id]);
        $theirs = RoomMusicTrack::create(['room_id' => $other->id, 'title_en' => 'Other', 'title_ar' => 'آخر', 'file_path' => 'other.mp3']);
        $this->actingAs($guest)->getJson('/api/music-tracks')->assertJsonCount(1, 'tracks')->assertJsonPath('tracks.0.id', $global->id);
        $this->getJson('/api/music-tracks?room_id='.$room->public_id)->assertJsonCount(2, 'tracks')->assertJsonMissing(['id' => $theirs->id]);
        $this->actingAs($outside)->getJson('/api/music-tracks?room_id='.$room->public_id)->assertForbidden();
        $this->actingAs($owner)->putJson($path.'/music', ['source' => 'library', 'track_id' => $theirs->id])->assertUnprocessable();
        $this->putJson($path.'/music', ['source' => 'library', 'track_id' => $mine->id])->assertOk();
    }

    public function test_invalid_empty_oversized_files_and_closed_rooms_do_not_store_files(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        foreach ([UploadedFile::fake()->create('bad.php', 1, 'audio/mpeg'), UploadedFile::fake()->create('bad.mp3', 1, 'text/plain'), UploadedFile::fake()->create('big.wav', 24577, 'audio/wav'), UploadedFile::fake()->create('empty.mp3', 0, 'audio/mpeg')] as $file) {
            $this->actingAs($owner)->postJson($path.'/music-uploads', ['title' => 'Song', 'file' => $file])->assertUnprocessable();
        }
        $this->assertSame([], Storage::disk('public')->allFiles());
        $this->assertDatabaseCount('room_music_uploads', 0);
        $room->update(['closed_at' => now()]);
        $this->postJson($path.'/music-uploads', ['title' => 'Song', 'file' => UploadedFile::fake()->create('song.mp3', 1, 'audio/mpeg')])->assertNotFound();
    }

    public function test_video_queues_in_private_storage_and_conversion_creates_one_audio_track(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        $upload = $this->video($room, $mod, $path);
        $source = $upload->source_path;
        Queue::assertPushedOn('room-media', ConvertRoomMusicVideo::class, fn ($job) => $job->connection === 'media');
        Storage::disk('local')->assertExists($source);
        $this->assertSame([], Storage::disk('public')->allFiles());
        $converter = $this->mock(VideoAudioConverter::class);
        $converter->shouldReceive('convert')->once()->andReturnUsing(function ($input, $output) {
            $this->assertFileExists($input);
            file_put_contents($output, 'test mp3 data');
        });
        $job = new ConvertRoomMusicVideo($upload->id, $source);
        $job->handle($converter);
        $upload->refresh();
        $this->assertSame('ready', $upload->status);
        $this->assertNull($upload->source_path);
        Storage::disk('local')->assertMissing($source);
        Storage::disk('public')->assertExists($upload->track->file_path);
        $this->actingAs($mod)->getJson($path.'/music-uploads')->assertJsonPath('uploads.0.track.id', $upload->track_id)->assertJsonMissingPath('uploads.0.source_path');
        $job->handle($converter);
        $this->assertDatabaseCount('room_music_tracks', 1);
        $this->assertSame(7, (int) $room->fresh()->music_revision);
    }

    public function test_conversion_errors_clean_private_and_partial_output_files(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        $upload = $this->video($room, $owner, $path);
        $source = $upload->source_path;
        $converter = $this->mock(VideoAudioConverter::class);
        $converter->shouldReceive('convert')->once()->andThrow(new MusicConversionException('no_audio'));
        (new ConvertRoomMusicVideo($upload->id, $source))->handle($converter);
        $this->assertSame('failed', $upload->fresh()->status);
        $this->assertSame('no_audio', $upload->fresh()->error_code);
        $this->assertSame([], Storage::disk('local')->allFiles());
        $this->assertSame([], Storage::disk('public')->allFiles());
        $this->assertDatabaseCount('room_music_tracks', 0);
    }

    public function test_permission_changes_during_conversion_prevent_publishing(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        $upload = $this->video($room, $mod, $path);
        $source = $upload->source_path;
        $converter = $this->mock(VideoAudioConverter::class);
        $converter->shouldReceive('convert')->once()->andReturnUsing(function ($input, $output) use ($room, $mod) {
            file_put_contents($output, 'test mp3');
            RoomMember::where(['room_id' => $room->id, 'user_id' => $mod->id])->update(['role' => 'member']);
        });
        (new ConvertRoomMusicVideo($upload->id, $source))->handle($converter);
        $this->assertSame('access_changed', $upload->fresh()->error_code);
        $this->assertDatabaseCount('room_music_tracks', 0);
        $this->assertSame([], Storage::disk('public')->allFiles());
    }

    public function test_timeout_cleanup_marks_upload_failed(): void
    {
        [$room,$owner,$mod,$guest,$outside,$path] = $this->fixture();
        $upload = $this->video($room, $owner, $path);
        (new ConvertRoomMusicVideo($upload->id,$upload->source_path))->failed(new \RuntimeException('Timeout'));
        $this->assertSame('failed',$upload->fresh()->status);
        $this->assertSame([],Storage::disk('local')->allFiles());
    }
}
