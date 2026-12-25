<?php

namespace Tests\Feature;

use App\Models\RoomMusicTrack;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class RoomMusicTest extends TestCase
{
    use RefreshDatabase;

    public function test_only_owner_controls_library_music_and_everyone_receives_state(): void
    {
        [$owner, $guest] = User::factory()->count(2)->create()->all();
        $track = RoomMusicTrack::create([
            'title_en' => 'Test track', 'title_ar' => 'مقطع تجريبي',
            'artist' => 'Artist', 'file_path' => 'room-music/test.mp3', 'is_active' => true,
        ]);
        $hidden = RoomMusicTrack::create([
            'title_en' => 'Hidden', 'title_ar' => 'مخفي',
            'file_path' => 'room-music/hidden.mp3', 'is_active' => false,
        ]);
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Music room', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        $this->getJson('/api/music-tracks')->assertOk()->assertJsonCount(1, 'tracks');

        $this->actingAs($guest)->putJson("/api/rooms/$id/music", [
            'source' => 'library', 'track_id' => $track->id,
        ])->assertForbidden();
        $this->actingAs($owner)->putJson("/api/rooms/$id/music", [
            'source' => 'library', 'track_id' => $hidden->id,
        ])->assertUnprocessable();
        $started = $this->putJson("/api/rooms/$id/music", [
            'source' => 'library', 'track_id' => $track->id,
        ])->assertOk()->assertJsonPath('room.music.source', 'library')
            ->assertJsonPath('room.music.track.id', $track->id)
            ->assertJsonPath('room.music.playing', true);
        $restarted = $this->putJson("/api/rooms/$id/music", [
            'source' => 'library', 'track_id' => $track->id,
        ])->assertOk();
        $this->assertGreaterThan($started->json('room.music.revision'),
            $restarted->json('room.music.revision'));
        $this->actingAs($guest)->getJson("/api/rooms/$id")
            ->assertOk()->assertJsonPath('data.music.track.title_en', 'Test track');
        $this->patchJson("/api/rooms/$id/music", ['action' => 'pause'])->assertForbidden();

        $this->actingAs($owner);
        $this->travel(5)->seconds();
        $paused = $this->patchJson("/api/rooms/$id/music", ['action' => 'pause'])
            ->assertOk()->assertJsonPath('room.music.playing', false);
        $this->assertGreaterThanOrEqual(5000, $paused->json('room.music.position_ms'));
        $this->patchJson("/api/rooms/$id/music", ['action' => 'seek', 'position_ms' => 30000])
            ->assertOk()->assertJsonPath('room.music.position_ms', 30000);
        $this->patchJson("/api/rooms/$id/music", ['action' => 'resume'])
            ->assertOk()->assertJsonPath('room.music.playing', true);
        $this->patchJson("/api/rooms/$id/music", ['action' => 'stop'])
            ->assertOk()->assertJsonPath('room.music', null);
    }

    public function test_youtube_url_is_canonicalized_and_untrusted_hosts_are_rejected(): void
    {
        $owner = User::factory()->create();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Music room', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        foreach ([
            'http://www.youtube.com/watch?v=dQw4w9WgXcQ',
            'https://www.youtube.com.evil.example/watch?v=dQw4w9WgXcQ',
            'https://youtu.be/not-valid',
            'https://www.youtube.com/playlist?list=dQw4w9WgXcQ',
        ] as $url) {
            $this->putJson("/api/rooms/$id/music", [
                'source' => 'youtube', 'youtube_url' => $url,
            ])->assertUnprocessable();
        }
        $this->putJson("/api/rooms/$id/music", [
            'source' => 'youtube', 'youtube_url' => 'https://youtu.be/dQw4w9WgXcQ?t=12',
        ])->assertOk()->assertJsonPath('room.music.youtube_id', 'dQw4w9WgXcQ')
            ->assertJsonPath('room.music.track', null);
    }

    public function test_admin_uploads_only_approved_audio(): void
    {
        Storage::fake('public');
        $admin = User::factory()->create(['is_admin' => true]);
        $this->actingAs($admin)->post('/admin/music-tracks', [
            'title_en' => 'My song', 'title_ar' => 'أغنيتي',
            'sort_order' => 1, 'is_active' => 1,
            'audio' => UploadedFile::fake()->create('song.mp3', 100, 'audio/mpeg'),
        ])->assertSessionHasErrors('rights_confirmed');
        $this->post('/admin/music-tracks', [
            'title_en' => 'My song', 'title_ar' => 'أغنيتي',
            'sort_order' => 1, 'is_active' => 1, 'rights_confirmed' => 1,
            'audio' => UploadedFile::fake()->create('song.mp3', 100, 'audio/mpeg'),
        ])->assertRedirectToRoute('admin.music-tracks.index');
        $track = RoomMusicTrack::firstOrFail();
        Storage::disk('public')->assertExists($track->file_path);
        $this->get('/admin/music-tracks')->assertOk()->assertSee('My song');

        $this->put('/admin/music-tracks/'.$track->id, [
            'title_en' => 'Updated song', 'title_ar' => 'أغنية محدثة',
            'sort_order' => 2, 'is_active' => 1,
        ])->assertRedirectToRoute('admin.music-tracks.index');
        $this->get('/admin/music-tracks')->assertOk()->assertSee('Updated song');
    }
}
