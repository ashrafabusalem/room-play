<?php

namespace Tests\Feature;

use Illuminate\Http\Testing\File;
use App\Models\User;
use App\Models\Room;
use App\Models\BoardGameSession;
use App\Models\FriendRequest;
use App\Models\RoomMember;
use App\Models\Gift;
use App\Models\Moment;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ProfileTest extends TestCase
{
    use RefreshDatabase;

    public function test_home_friend_suggestions_include_people_outside_rooms_but_not_existing_connections(): void
    {
        [$viewer, $visible, $blocked, $friend, $pending, $idle] = User::factory()->count(6)->create()->all();
        $room = Room::create(['host_user_id' => $visible->id, 'name' => 'Hangout']);
        foreach ([$visible, $blocked, $friend] as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id,
                'joined_at' => now(), 'last_seen_at' => now()]);
        }
        $viewer->blockedUsers()->attach($blocked);
        FriendRequest::create(['requester_id' => $viewer->id, 'addressee_id' => $friend->id,
            'status' => 'accepted']);
        FriendRequest::create(['requester_id' => $viewer->id, 'addressee_id' => $pending->id,
            'status' => 'pending']);

        $this->actingAs($viewer)->getJson('/api/social/suggestions')->assertOk()
            ->assertJsonCount(1, 'users')
            ->assertJsonPath('users.0.id', $visible->public_id)
            ->assertJsonPath('users.0.room_id', $room->public_id);
        $this->getJson('/api/social/people')->assertOk()
            ->assertJsonCount(2, 'users')
            ->assertJsonPath('users.0.id', $visible->public_id)
            ->assertJsonPath('users.0.room_id', $room->public_id)
            ->assertJsonPath('users.1.id', $idle->public_id)
            ->assertJsonPath('users.1.room_id', null);

        $room->update(['closed_at' => now()]);
        $this->getJson('/api/social/suggestions')->assertJsonCount(0, 'users');
        $this->getJson('/api/social/people')->assertJsonCount(2, 'users')
            ->assertJsonPath('users.0.id', $idle->public_id)
            ->assertJsonPath('users.0.room_id', null);
    }

    public function test_profile_details_use_real_rooms_games_gifts_and_moments(): void
    {
        [$viewer, $person] = User::factory()->count(2)->create()->all();
        $room = Room::create(['host_user_id' => $person->id, 'name' => 'Chess Club']);
        BoardGameSession::create(['room_id' => $room->id, 'host_user_id' => $person->id,
            'game' => 'ludo', 'status' => 'finished', 'players' => [$person->id],
            'played_user_ids' => [$person->id]]);
        $gift = Gift::query()->firstOrFail();
        \Illuminate\Support\Facades\DB::table('room_gifts')->insert([
            'room_id' => $room->id, 'gift_id' => $gift->id,
            'sender_id' => $viewer->id, 'recipient_id' => $person->id,
            'price' => $gift->price, 'created_at' => now(),
        ]);
        Moment::create(['user_id' => $person->id, 'request_id' => (string) \Illuminate\Support\Str::uuid(),
            'caption' => 'Hello']);

        $this->actingAs($viewer)->getJson("/api/profiles/{$person->public_id}")->assertOk()
            ->assertJsonPath('profile.rooms.0.name', 'Chess Club')
            ->assertJsonPath('profile.game_stats.0.matches_played', 1)
            ->assertJsonPath('profile.gifts.0.received_count', 1)
            ->assertJsonPath('profile.moments_count', 1);
        $this->getJson('/api/moments?feed=explore&user='.$person->public_id)->assertOk()
            ->assertJsonCount(1, 'posts')
            ->assertJsonPath('posts.0.caption', 'Hello');
    }

    public function test_user_can_update_and_view_a_profile(): void
    {
        $me = User::factory()->create();
        $other = User::factory()->create(['name' => 'Other']);

        $this->actingAs($me)->patchJson('/api/profile', ['bio' => 'Hello', 'dm_privacy' => 'followers'])
            ->assertOk()->assertJsonPath('user.bio', 'Hello');
        $this->actingAs($me)->getJson("/api/profiles/{$other->public_id}")
            ->assertOk()->assertJsonPath('profile.name', 'Other')->assertJsonPath('profile.is_following', false);
    }

    public function test_profile_visitors_are_private_and_blocked_users_are_hidden(): void
    {
        [$owner, $visitor, $blocked] = User::factory()->count(3)->create()->all();
        $this->actingAs($visitor)->getJson("/api/profiles/{$owner->public_id}")->assertOk();
        $this->getJson("/api/profiles/{$owner->public_id}")->assertOk();
        $this->actingAs($blocked)->getJson("/api/profiles/{$owner->public_id}")->assertOk();
        $this->assertDatabaseCount('profile_visits', 2);
        $this->actingAs($owner)->getJson('/api/profile/visitors')->assertOk()
            ->assertJsonCount(2, 'visitors');
        $this->getJson("/api/profiles/{$owner->public_id}")->assertOk();
        $this->assertDatabaseCount('profile_visits', 2); // Self-views are excluded.
        $owner->blockedUsers()->attach($blocked);
        $this->getJson('/api/profile/visitors')->assertOk()->assertJsonCount(1, 'visitors')
            ->assertJsonPath('visitors.0.id', $visitor->public_id);
        $this->actingAs($visitor)->getJson('/api/profile/visitors')->assertJsonCount(0, 'visitors');
    }

    public function test_only_a_friend_sees_active_game_to_watch(): void
    {
        [$player, $friend, $stranger] = User::factory()->count(3)->create()->all();
        $room = Room::create(['host_user_id' => $player->id, 'name' => 'Play']);
        BoardGameSession::create(['room_id' => $room->id, 'host_user_id' => $player->id,
            'game' => 'pool', 'status' => 'active', 'players' => [$player->id, $friend->id]]);
        $this->actingAs($stranger)->getJson("/api/profiles/{$player->public_id}")
            ->assertJsonPath('profile.active_game', null);
        FriendRequest::create(['requester_id' => $player->id, 'addressee_id' => $friend->id,
            'status' => 'accepted']);
        $this->actingAs($friend)->getJson("/api/profiles/{$player->public_id}")
            ->assertJsonPath('profile.active_game.room_id', $room->public_id)
            ->assertJsonPath('profile.active_game.game', 'pool');
        $friend->blockedUsers()->attach($player);
        $this->getJson("/api/profiles/{$player->public_id}")
            ->assertJsonPath('profile.active_game', null);
    }

    public function test_follow_block_and_unblock_are_server_owned(): void
    {
        $me = User::factory()->create();
        $other = User::factory()->create();

        $this->actingAs($me)->postJson("/api/profiles/{$other->public_id}/follow")->assertOk();
        $this->assertDatabaseHas('user_follows', ['follower_id' => $me->id, 'followed_id' => $other->id]);
        $this->actingAs($me)->postJson("/api/profiles/{$other->public_id}/block")->assertOk();
        $this->assertDatabaseMissing('user_follows', ['follower_id' => $me->id, 'followed_id' => $other->id]);
        $this->assertDatabaseHas('user_blocks', ['blocker_id' => $me->id, 'blocked_id' => $other->id]);
        $this->actingAs($me)->deleteJson("/api/profiles/{$other->public_id}/block")->assertOk();
    }

    public function test_user_can_list_and_unblock_blocked_accounts(): void
    {
        $me = User::factory()->create();
        $blocked = User::factory()->create(['name' => 'Blocked Person']);
        $me->blockedUsers()->attach($blocked);

        $this->actingAs($me)->getJson('/api/profile/blocked-users')
            ->assertOk()
            ->assertJsonPath('users.0.id', $blocked->public_id)
            ->assertJsonPath('users.0.name', 'Blocked Person');

        $this->actingAs($me)->deleteJson("/api/profiles/{$blocked->public_id}/block")->assertOk();
        $this->assertDatabaseMissing('user_blocks', ['blocker_id' => $me->id, 'blocked_id' => $blocked->id]);
    }

    public function test_blocking_and_privacy_prevent_direct_messages(): void
    {
        $sender = User::factory()->create();
        $recipient = User::factory()->create(['dm_privacy' => 'nobody']);
        $this->actingAs($sender)->postJson('/api/conversations', ['user_id' => $recipient->public_id])->assertForbidden();

        $recipient->forceFill(['dm_privacy' => 'followers'])->save();
        $this->actingAs($sender)->postJson('/api/conversations', ['user_id' => $recipient->public_id])->assertForbidden();
        $this->actingAs($sender)->postJson("/api/profiles/{$recipient->public_id}/follow")->assertOk();
        $this->actingAs($sender)->postJson('/api/conversations', ['user_id' => $recipient->public_id])->assertCreated();
    }

    public function test_user_can_report_another_user(): void
    {
        $reporter = User::factory()->create();
        $reported = User::factory()->create();
        $this->actingAs($reporter)->postJson("/api/profiles/{$reported->public_id}/reports", ['reason' => 'spam', 'details' => 'Repeated ads'])->assertCreated();
        $this->assertDatabaseHas('user_reports', ['reporter_id' => $reporter->id, 'reported_id' => $reported->id, 'status' => 'pending']);
    }

    public function test_user_can_upload_and_replace_an_avatar(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $first = $this->actingAs($user)->post('/api/profile/avatar', [
            'avatar' => $this->fakePng('first.png'),
        ])->assertOk()->json('user.avatar_url');
        $oldPath = $user->refresh()->avatar_path;
        Storage::disk('public')->assertExists($oldPath);

        $this->actingAs($user)->post('/api/profile/avatar', [
            'avatar' => $this->fakePng('second.png'),
        ])->assertOk();
        Storage::disk('public')->assertMissing($oldPath);
        $this->assertNotNull($first);
    }

    public function test_only_the_owner_can_upload_and_replace_a_profile_banner(): void
    {
        Storage::fake('public');
        [$owner, $viewer] = User::factory()->count(2)->create()->all();

        $this->actingAs($owner)->post('/api/profile/banner', [
            'banner' => $this->fakePng('first.png'),
        ])->assertOk()->assertJsonStructure(['user' => ['banner_url']]);
        $firstPath = $owner->refresh()->banner_path;
        Storage::disk('public')->assertExists($firstPath);
        $this->actingAs($viewer)->getJson("/api/profiles/{$owner->public_id}")
            ->assertOk()->assertJsonPath('profile.banner_url', $owner->bannerUrl());

        $this->actingAs($owner)->post('/api/profile/banner', [
            'banner' => $this->fakePng('second.png'),
        ])->assertOk();
        $secondPath = $owner->refresh()->banner_path;
        $this->assertNotSame($firstPath, $secondPath);
        Storage::disk('public')->assertMissing($firstPath);
        Storage::disk('public')->assertExists($secondPath);

        $this->actingAs($viewer)->postJson('/api/profile/banner', [
            'banner' => 'not-an-image',
        ])->assertUnprocessable()->assertJsonValidationErrors('banner');
        $this->assertNull($viewer->refresh()->banner_path);
    }

    private function fakePng(string $name): File
    {
        return UploadedFile::fake()->createWithContent(
            $name,
            base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='),
        );
    }
}
