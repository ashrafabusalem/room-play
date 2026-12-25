<?php

namespace Tests\Feature;

use App\Models\{Room, RoomMember, User};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomExperienceTest extends TestCase
{
    use RefreshDatabase;

    public function test_room_types_are_saved_and_no_one_is_automatically_seated(): void
    {
        foreach (['normal', 'wedding', 'cinema'] as $type) {
            $owner = User::factory()->create();
            $json = $this->actingAs($owner, 'sanctum')->postJson('/api/rooms', ['name'=>'New room', 'language'=>'EN', 'room_type'=>$type, 'seat_count'=>6])
                ->assertCreated()->assertJsonPath('room.room_type', $type)->assertJsonCount(6, 'room.seats')->json('room');
            $this->assertCount(0, array_filter($json['seats'], fn ($s) => $s['user'] !== null));
        }
        $this->actingAs(User::factory()->create(), 'sanctum')->postJson('/api/rooms', ['name'=>'Bad type', 'language'=>'EN', 'room_type'=>'invalid'])->assertUnprocessable();
    }

    public function test_managers_assign_different_people_to_reserved_wedding_seats_and_each_chooses_when_to_sit(): void
    {
        [$owner, $bride, $guest, $outside] = User::factory()->count(4)->create()->all();
        $id = $this->actingAs($owner, 'sanctum')->postJson('/api/rooms', ['name'=>'Wedding', 'language'=>'EN', 'room_type'=>'wedding'])->json('room.id');
        $this->actingAs($bride, 'sanctum')->postJson("/api/rooms/$id/join")->assertOk();
        $this->actingAs($guest, 'sanctum')->postJson("/api/rooms/$id/join")->assertOk();
        $this->putJson("/api/rooms/$id/seats/1")->assertForbidden();
        $this->patchJson("/api/rooms/$id/wedding", ['groom_id'=>$owner->public_id, 'bride_id'=>$bride->public_id])->assertForbidden();
        $this->actingAs($owner, 'sanctum')->patchJson("/api/rooms/$id/wedding", ['groom_id'=>$owner->public_id, 'bride_id'=>$owner->public_id])->assertUnprocessable();
        $this->patchJson("/api/rooms/$id/wedding", ['groom_id'=>$owner->public_id, 'bride_id'=>$outside->public_id])->assertUnprocessable();
        $this->patchJson("/api/rooms/$id/wedding", ['groom_id'=>$owner->public_id, 'bride_id'=>$bride->public_id])
            ->assertOk()->assertJsonPath('room.wedding.bride.id', $bride->public_id)->assertJsonPath('room.seats.0.user', null);
        $this->putJson("/api/rooms/$id/seats/1")->assertOk()->assertJsonPath('room.seats.0.user.id', $owner->public_id);
        $this->actingAs($bride, 'sanctum')->putJson("/api/rooms/$id/seats/1")->assertForbidden();
        $this->putJson("/api/rooms/$id/seats/2")->assertOk()->assertJsonPath('room.seats.1.user.id', $bride->public_id);
        $this->actingAs($guest, 'sanctum')->putJson("/api/rooms/$id/seats/3")->assertOk();
        $room = Room::where('public_id', $id)->firstOrFail();
        RoomMember::where(['room_id'=>$room->id, 'user_id'=>$guest->id])->update(['role'=>'moderator']);
        $this->patchJson("/api/rooms/$id/wedding", ['groom_id'=>$owner->public_id, 'bride_id'=>$guest->public_id])->assertOk()->assertJsonPath('room.seats.1.user', null);
    }

    public function test_changing_type_preserves_membership_and_frees_reserved_positions(): void
    {
        $owner = User::factory()->create();
        $id = $this->actingAs($owner, 'sanctum')->postJson('/api/rooms', ['name'=>'My room', 'language'=>'EN'])->json('room.id');
        $this->putJson("/api/rooms/$id/seats/1")->assertOk();
        $settings = ['name'=>'My room', 'language'=>'EN', 'tag'=>'party', 'is_locked'=>false, 'room_type'=>'wedding'];
        $this->patchJson("/api/rooms/$id/settings", $settings)->assertOk()->assertJsonPath('room.room_type', 'wedding')->assertJsonPath('room.seats.0.user', null)->assertJsonPath('room.member_count', 1);
        $this->patchJson("/api/rooms/$id/settings", [...$settings, 'room_type'=>'cinema'])->assertOk()->assertJsonPath('room.wedding', null);
    }

    public function test_youtube_snapshot_uses_shared_clock_and_stale_commands_cannot_override_newer_state(): void
    {
        [$owner, $guest, $outside] = User::factory()->count(3)->create()->all();
        $id = $this->actingAs($owner, 'sanctum')->postJson('/api/rooms', ['name'=>'Cinema', 'language'=>'EN', 'room_type'=>'cinema'])->json('room.id');
        $start = $this->putJson("/api/rooms/$id/music", ['source'=>'youtube', 'youtube_url'=>'https://youtu.be/dQw4w9WgXcQ'])->assertOk()->json('room.music');
        $this->actingAs($outside, 'sanctum')->getJson("/api/rooms/$id/music")->assertForbidden();
        $this->actingAs($guest, 'sanctum')->postJson("/api/rooms/$id/join")->assertOk();
        $this->travel(30)->seconds();
        $snapshot = $this->getJson("/api/rooms/$id/music")->assertOk()->json('music');
        $this->assertGreaterThanOrEqual(30000, $snapshot['server_time_ms'] - $snapshot['changed_at_ms']);
        $this->patchJson("/api/rooms/$id/music", ['action'=>'pause'])->assertForbidden();
        $this->actingAs($owner, 'sanctum')->patchJson("/api/rooms/$id/music", ['action'=>'pause', 'position_ms'=>27000, 'expected_revision'=>$start['revision']])
            ->assertOk()->assertJsonPath('room.music.position_ms', 27000)->assertJsonPath('room.music.playing', false);
        $this->patchJson("/api/rooms/$id/music", ['action'=>'seek', 'position_ms'=>1000, 'expected_revision'=>$start['revision']])->assertConflict();
        $this->actingAs($guest, 'sanctum')->getJson("/api/rooms/$id/music")->assertJsonPath('music.position_ms', 27000)->assertJsonPath('music.playing', false);
        $stop = $this->actingAs($owner, 'sanctum')->patchJson("/api/rooms/$id/music", ['action'=>'stop'])->assertOk()->json('room.music_revision');
        $this->actingAs($guest, 'sanctum')->getJson("/api/rooms/$id/music")->assertJsonPath('music', null)->assertJsonPath('music_revision', $stop);
    }

    public function test_room_discovery_can_filter_weddings_and_cinemas(): void
    {
        $user = User::factory()->create();
        foreach (['normal', 'wedding', 'cinema'] as $type) Room::create(['name'=>$type, 'host_user_id'=>$user->id, 'room_type'=>$type]);
        $this->actingAs($user, 'sanctum')->getJson('/api/rooms?filter=wedding')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.room_type', 'wedding');
        $this->getJson('/api/rooms?filter=cinema')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.room_type', 'cinema');
    }

    public function test_admin_can_change_room_experience_without_changing_membership(): void
    {
        $owner = User::factory()->create();
        $room = Room::create(['name'=>'Social room', 'host_user_id'=>$owner->id]);
        RoomMember::create(['room_id'=>$room->id, 'user_id'=>$owner->id]);
        $url = '/admin/rooms/'.$room->public_id.'/experience';
        $this->actingAs($owner)->put($url, ['room_type'=>'cinema'])->assertForbidden();
        $admin = User::factory()->create(['is_admin'=>true]);
        $this->actingAs($admin)->get('/admin/rooms/'.$room->public_id.'/edit')->assertOk()->assertSee('Room experience');
        $this->put($url, ['room_type'=>'cinema'])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('cinema', $room->fresh()->room_type);
        $this->assertDatabaseHas('room_members', ['room_id'=>$room->id, 'user_id'=>$owner->id]);
        $this->assertDatabaseHas('admin_audits', ['action'=>'room.experience_updated']);
    }
}
