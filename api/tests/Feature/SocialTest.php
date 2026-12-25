<?php

namespace Tests\Feature;

use App\Events\FriendRequestArrived;
use App\Models\FriendRequest;
use App\Models\Room;
use App\Models\RoomBan;
use App\Models\RoomMember;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Tests\TestCase;

class SocialTest extends TestCase
{
    use RefreshDatabase;

    public function test_friend_request_can_be_sent_accepted_listed_and_removed(): void
    {
        Event::fake([FriendRequestArrived::class]);
        $one = User::factory()->create();
        $two = User::factory()->create();
        $this->actingAs($one)->postJson("/api/friend-requests/{$two->public_id}")->assertCreated();
        $this->actingAs($one)->getJson("/api/profiles/{$two->public_id}")
            ->assertJsonPath('profile.friendship_status', 'pending')
            ->assertJsonPath('profile.friend_request_direction', 'sent');
        $request = FriendRequest::firstOrFail();
        Event::assertDispatched(FriendRequestArrived::class,
            fn ($event) => $event->recipientPublicId === $two->public_id
                && $event->requestId === $request->id);
        $this->actingAs($two)->getJson('/api/friend-requests')->assertJsonPath('requests.0.user.id', $one->public_id);
        $this->actingAs($two)->patchJson("/api/friend-requests/{$request->id}", ['accept' => true])->assertOk();
        $this->assertDatabaseCount('profile_relationships', 0);
        $this->actingAs($one)->getJson("/api/profiles/{$two->public_id}")->assertJsonPath('profile.friendship_status', 'accepted');
        $this->actingAs($one)->getJson('/api/friends')->assertJsonPath('friends.0.id', $two->public_id);
        $this->actingAs($one)->deleteJson("/api/friends/{$two->public_id}")->assertOk();
        $this->assertDatabaseMissing('friend_requests', ['id' => $request->id]);
    }

    public function test_host_can_invite_friends_and_nonfriends_but_not_blocked_or_banned_users(): void
    {
        $host = User::factory()->create();
        $friend = User::factory()->create();
        $stranger = User::factory()->create();
        $blocked = User::factory()->create();
        $banned = User::factory()->create();
        $member = User::factory()->create();
        $room = Room::create(['host_user_id' => $host->id, 'name' => 'Friends Room', 'language' => 'EN']);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $host->id, 'role' => 'host']);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id, 'role' => 'member']);
        FriendRequest::create(['requester_id' => $host->id, 'addressee_id' => $friend->id, 'status' => 'accepted', 'responded_at' => now()]);
        $host->blockedUsers()->attach($blocked);
        RoomBan::create(['room_id' => $room->id, 'user_id' => $banned->id, 'banned_by' => $host->id]);

        $this->actingAs($member)->postJson("/api/rooms/{$room->public_id}/invitations/{$stranger->public_id}")->assertForbidden();
        $this->actingAs($host)->postJson("/api/rooms/{$room->public_id}/invitations/{$blocked->public_id}")->assertForbidden();
        $this->postJson("/api/rooms/{$room->public_id}/invitations/{$banned->public_id}")->assertForbidden();
        $strangerInvitationId = $this->postJson("/api/rooms/{$room->public_id}/invitations/{$stranger->public_id}")
            ->assertCreated()->json('invitation_id');
        $this->postJson("/api/rooms/{$room->public_id}/invitations/{$stranger->public_id}")
            ->assertOk()->assertJsonPath('already_pending', true)
            ->assertJsonPath('invitation_id', $strangerInvitationId);
        $this->actingAs($host)->postJson("/api/rooms/{$room->public_id}/invitations/{$friend->public_id}")->assertCreated();
        $invitationId = $this->actingAs($friend)->getJson('/api/room-invitations')->assertJsonPath('invitations.0.room.id', $room->public_id)->json('invitations.0.id');
        $this->actingAs($friend)->patchJson("/api/room-invitations/{$invitationId}", ['accept' => true])->assertOk();
        $this->assertDatabaseHas('room_members', ['room_id' => $room->id, 'user_id' => $friend->id]);
        $this->actingAs($stranger)->patchJson("/api/room-invitations/{$strangerInvitationId}", ['accept' => true])->assertOk();
        $this->assertDatabaseHas('room_members', ['room_id' => $room->id, 'user_id' => $stranger->id]);
    }

    public function test_search_reports_friendship_and_deleted_accounts_do_not_break_the_friend_list(): void
    {
        [$viewer, $friend, $deleted, $pending] = User::factory()->count(4)->create()->all();
        foreach ([$friend, $deleted] as $person) {
            FriendRequest::create([
                'requester_id' => $viewer->id, 'addressee_id' => $person->id, 'status' => 'accepted',
            ]);
        }
        FriendRequest::create([
            'requester_id' => $pending->id, 'addressee_id' => $viewer->id, 'status' => 'pending',
        ]);
        $deleted->delete();

        $this->actingAs($viewer)->getJson('/api/friends')->assertOk()
            ->assertJsonCount(1, 'friends')->assertJsonPath('friends.0.id', $friend->public_id);
        $this->getJson("/api/search?q={$friend->public_id}")->assertOk()
            ->assertJsonPath('users.0.friendship_status', 'accepted');
        $this->getJson("/api/search?q={$pending->public_id}")->assertOk()
            ->assertJsonPath('users.0.friend_request_direction', 'received');
        $this->actingAs($pending)->getJson("/api/search?q={$viewer->public_id}")->assertOk()
            ->assertJsonPath('users.0.friend_request_direction', 'sent');
    }

    public function test_blocking_removes_friendship(): void
    {
        $one = User::factory()->create();
        $two = User::factory()->create();
        FriendRequest::create(['requester_id' => $one->id, 'addressee_id' => $two->id, 'status' => 'accepted']);
        $this->actingAs($one)->postJson("/api/profiles/{$two->public_id}/block")->assertOk();
        $this->assertDatabaseCount('friend_requests', 0);
    }

    public function test_owner_can_remove_a_follower_without_unfollowing_other_people(): void
    {
        [$owner, $follower, $other] = User::factory()->count(3)->create()->all();
        $follower->following()->attach($owner);
        $owner->following()->attach($other);
        $this->actingAs($owner)->deleteJson("/api/social/followers/{$follower->public_id}")->assertOk();
        $this->assertDatabaseMissing('user_follows', ['follower_id' => $follower->id, 'followed_id' => $owner->id]);
        $this->assertDatabaseHas('user_follows', ['follower_id' => $owner->id, 'followed_id' => $other->id]);
    }

    public function test_public_profile_social_lists_show_the_selected_users_connections(): void
    {
        [$viewer, $owner, $friend, $follower, $following, $blocked] = User::factory()->count(6)->create()->all();
        FriendRequest::create(['requester_id' => $owner->id, 'addressee_id' => $friend->id,
            'status' => 'accepted', 'responded_at' => now()]);
        FriendRequest::create(['requester_id' => $blocked->id, 'addressee_id' => $owner->id,
            'status' => 'accepted', 'responded_at' => now()]);
        $follower->following()->attach($owner);
        $owner->following()->attach($following);
        $viewer->blockedUsers()->attach($blocked);

        $this->actingAs($viewer)->getJson("/api/profiles/{$owner->public_id}")
            ->assertOk()->assertJsonPath('profile.friends_count', 2);
        $this->getJson("/api/profiles/{$owner->public_id}/social/friends")
            ->assertOk()->assertJsonCount(1, 'users')
            ->assertJsonPath('users.0.id', $friend->public_id);
        $this->getJson("/api/profiles/{$owner->public_id}/social/followers")
            ->assertOk()->assertJsonPath('users.0.id', $follower->public_id);
        $this->getJson("/api/profiles/{$owner->public_id}/social/following")
            ->assertOk()->assertJsonPath('users.0.id', $following->public_id);
        $this->getJson("/api/profiles/{$owner->public_id}/social/invalid")->assertNotFound();
        $this->getJson("/api/profiles/{$blocked->public_id}/social/friends")->assertForbidden();
    }
}
