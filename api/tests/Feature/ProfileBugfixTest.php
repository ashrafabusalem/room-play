<?php

namespace Tests\Feature;

use App\Models\FriendRequest;
use App\Models\ProfileRelationship;
use App\Models\Room;
use App\Models\RoomInvitation;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProfileBugfixTest extends TestCase
{
    use RefreshDatabase;

    public function test_friend_requests_survive_a_deleted_or_suspended_requester(): void
    {
        [$me, $deleted, $suspended, $active] = User::factory()->count(4)->create()->all();
        foreach ([$deleted, $suspended, $active] as $sender) {
            FriendRequest::create(['requester_id' => $sender->id, 'addressee_id' => $me->id]);
        }
        $deleted->delete();
        $suspended->forceFill(['blocked_at' => now()])->save();
        Sanctum::actingAs($me);

        $this->getJson('/api/friend-requests')->assertOk()
            ->assertJsonCount(1, 'requests')
            ->assertJsonPath('requests.0.user.id', $active->public_id);
    }

    public function test_room_invitations_survive_a_deleted_inviter(): void
    {
        [$me, $deleted, $host] = User::factory()->count(3)->create()->all();
        $room = Room::create(['host_user_id' => $host->id, 'name' => 'Hangout']);
        RoomInvitation::create(['room_id' => $room->id, 'invitee_id' => $me->id,
            'inviter_id' => $deleted->id, 'status' => 'pending']);
        $deleted->delete();
        Sanctum::actingAs($me);

        $this->getJson('/api/room-invitations')->assertOk()->assertJsonCount(0, 'invitations');
    }

    public function test_profile_counts_match_the_lists_they_open(): void
    {
        [$me, $deleted, $suspended, $active] = User::factory()->count(4)->create()->all();
        foreach ([$deleted, $suspended, $active] as $person) {
            FriendRequest::create(['requester_id' => $person->id, 'addressee_id' => $me->id,
                'status' => 'accepted', 'responded_at' => now()]);
            $person->following()->attach($me->id);
            $me->following()->attach($person->id);
        }
        $deleted->delete();
        $suspended->forceFill(['blocked_at' => now()])->save();
        Sanctum::actingAs($me);

        $this->getJson('/api/profiles/'.$me->public_id)->assertOk()
            ->assertJsonPath('profile.friends_count', 1)
            ->assertJsonPath('profile.followers_count', 1)
            ->assertJsonPath('profile.following_count', 1);
        $this->getJson('/api/social/followers')->assertJsonCount(1, 'users');
        $this->getJson('/api/social/following')->assertJsonCount(1, 'users');
        $this->getJson('/api/friends')->assertJsonCount(1, 'friends');
    }

    public function test_relationship_partner_keeps_the_avatar_frame(): void
    {
        [$me, $partner] = User::factory()->count(2)->create()->all();
        ProfileRelationship::create(['user_low_id' => $me->id, 'user_high_id' => $partner->id,
            'requested_by_id' => $me->id, 'type' => 'married', 'status' => 'accepted', 'accepted_at' => now()]);
        Sanctum::actingAs($me);

        $partnerJson = $this->getJson('/api/profiles/'.$me->public_id)->assertOk()
            ->json('profile.relationships.0.partner');
        $this->assertArrayHasKey('avatar_frame', $partnerJson);
    }
}
