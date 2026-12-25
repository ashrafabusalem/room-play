<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomSpeakerInvitationTest extends TestCase
{
    use RefreshDatabase;

    public function test_private_invitation_can_be_ignored_or_accepted_once_with_mic_muted(): void
    {
        [$owner, $listener, $other] = User::factory()->count(3)->create()->all();
        $id = $this->actingAs($owner)->postJson('/api/rooms', ['name' => 'Speaker room', 'language' => 'EN'])->assertCreated()->json('room.id');
        $path = "/api/rooms/$id";
        $invite = "$path/speaker-invitations";
        $this->actingAs($other)->postJson("$path/join")->assertOk();
        $this->actingAs($listener)->postJson("$path/join")->assertOk();
        $this->postJson("$invite/{$other->public_id}")->assertForbidden();
        $this->actingAs($owner)->postJson("$invite/{$listener->public_id}")->assertOk();
        $this->actingAs($other)->getJson($path)->assertJsonPath('speaker_invitation', null);
        $token = $this->actingAs($listener)->getJson($path)->assertOk()->json('speaker_invitation.token');
        $this->assertNotEmpty($token);
        $this->actingAs($other)->patchJson("$invite/$token", ['accept' => true])->assertNotFound();
        $this->actingAs($listener)->patchJson("$invite/$token", ['accept' => false])->assertOk();
        $this->assertDatabaseMissing('room_seats', ['user_id' => $listener->id]);
        $this->patchJson("$invite/$token", ['accept' => true])->assertNotFound();
        $this->actingAs($owner)->postJson("$invite/{$listener->public_id}")->assertOk();
        $token = $this->actingAs($listener)->getJson($path)->json('speaker_invitation.token');
        $this->patchJson("$invite/$token", ['accept' => true])->assertOk()
            ->assertJsonPath('room.seats.0.user.id', $listener->public_id)
            ->assertJsonPath('room.seats.0.mic_muted', true);
        $this->getJson($path)->assertJsonPath('speaker_invitation', null);
    }

    public function test_judge_calls_assigned_defense_and_cannot_invite_an_unassigned_audience_member(): void
    {
        [$owner, $judge, $defense, $audience, $claimant] = User::factory()->count(5)->create()->all();
        $id = $this->actingAs($owner)->postJson('/api/rooms', [
            'name' => 'Court', 'language' => 'EN', 'room_type' => 'courtroom', 'seat_count' => 8,
        ])->assertCreated()->json('room.id');
        $path = "/api/rooms/$id";
        foreach ([$judge, $defense, $audience, $claimant] as $person) {
            $this->actingAs($person)->postJson("$path/join")->assertOk();
        }
        $roles = ['judge' => $judge->public_id, 'lawyer_one' => null, 'lawyer_two' => $defense->public_id, 'defendant' => null, 'witness' => null];
        $this->actingAs($owner)->patchJson("$path/courtroom", ['roles' => [...$roles, 'claimant' => $claimant->public_id]])->assertOk();
        $this->patchJson("$path/courtroom", ['roles' => $roles])->assertOk()->assertJsonPath('room.courtroom.claimant.id', $claimant->public_id);
        $this->actingAs($judge)->putJson("$path/seats/1")->assertOk();
        $this->postJson("$path/speaker-invitations/{$audience->public_id}")->assertForbidden();
        $this->postJson("$path/speaker-invitations/{$defense->public_id}")->assertOk();
        $token = $this->actingAs($defense)->getJson($path)->assertJsonPath('speaker_invitation.position', 3)->json('speaker_invitation.token');
        $this->patchJson("$path/speaker-invitations/$token", ['accept' => true])->assertOk()->assertJsonPath('room.seats.2.user.id', $defense->public_id);
        $this->actingAs($audience)->putJson("$path/seats/6")->assertForbidden();
    }

    public function test_permanent_room_ban_can_be_edited_to_a_timed_one_and_unbanned(): void
    {
        [$owner, $visitor] = User::factory()->count(2)->create()->all();
        $id = $this->actingAs($owner)->postJson('/api/rooms', ['name' => 'Room', 'language' => 'EN'])->assertCreated()->json('room.id');
        $path = "/api/rooms/$id";
        $ban = "$path/bans/{$visitor->public_id}";
        $this->actingAs($visitor)->postJson("$path/join")->assertOk();
        $room = Room::where('public_id', $id)->firstOrFail();
        $this->putJson("$path/seats/1")->assertOk();
        $this->actingAs($owner)->postJson($ban, ['permanent' => true])->assertOk();
        $this->assertDatabaseMissing('room_seats', ['room_id' => $room->id, 'user_id' => $visitor->id]);
        $this->getJson("$path/bans")->assertJsonCount(1, 'users')->assertJsonPath('users.0.expires_at', null);
        $this->travel(2)->days();
        $this->actingAs($visitor)->postJson("$path/join")->assertForbidden();
        $this->postJson($ban, ['duration_minutes' => 5])->assertForbidden();
        $this->actingAs($owner)->postJson($ban, ['duration_minutes' => 5])->assertOk();
        $this->assertNotNull($this->getJson("$path/bans")->json('users.0.expires_at'));
        $this->deleteJson($ban)->assertOk();
        $this->actingAs($visitor)->postJson("$path/join")->assertOk();
    }
}
