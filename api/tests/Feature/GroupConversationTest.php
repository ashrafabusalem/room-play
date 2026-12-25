<?php

namespace Tests\Feature;

use App\Models\{FriendRequest, User};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class GroupConversationTest extends TestCase
{
    use RefreshDatabase;

    private function friend(User $a, User $b): void
    {
        FriendRequest::create(['requester_id'=>$a->id, 'addressee_id'=>$b->id, 'status'=>'accepted']);
    }

    public function test_group_messages_appear_in_inbox_are_retry_safe_and_unread_is_per_member(): void
    {
        $one = User::factory()->create(); $two = User::factory()->create(); $three = User::factory()->create();
        $this->friend($one, $two); $this->friend($one, $three);
        $id = $this->actingAs($one, 'sanctum')->postJson('/api/group-conversations', ['name'=>'Game night', 'members'=>[$two->public_id, $three->public_id]])->assertCreated()->json('conversation.id');
        $body = ['text'=>'Hello everyone', 'client_id'=>(string)Str::uuid()];
        $this->postJson("/api/group-conversations/$id/messages", $body)->assertCreated()->assertJsonPath('message.text', 'Hello everyone');
        $this->postJson("/api/group-conversations/$id/messages", $body)->assertOk();
        $this->assertDatabaseCount('group_messages', 1);
        $this->assertDatabaseCount('app_notifications', 4);
        $this->actingAs($two, 'sanctum')->getJson('/api/conversations')->assertJsonPath('conversations.0.is_group', true)->assertJsonPath('conversations.0.unread_count', 1);
        $this->getJson("/api/group-conversations/$id")->assertOk()->assertJsonCount(3, 'members')->assertJsonPath('messages.0.text', 'Hello everyone');
        $this->getJson('/api/conversations')->assertJsonPath('conversations.0.unread_count', 0);
        $this->actingAs($three, 'sanctum')->getJson('/api/conversations')->assertJsonPath('conversations.0.unread_count', 1);
    }

    public function test_non_members_cannot_read_send_rename_or_manage_members(): void
    {
        $one = User::factory()->create(); $two = User::factory()->create(); $out = User::factory()->create();
        $this->friend($one, $two);
        $id = $this->actingAs($one, 'sanctum')->postJson('/api/group-conversations', ['name'=>'Private', 'members'=>[$two->public_id]])->json('conversation.id');
        $this->actingAs($out, 'sanctum')->getJson("/api/group-conversations/$id")->assertForbidden();
        $this->postJson("/api/group-conversations/$id/messages", ['text'=>'x', 'client_id'=>(string)Str::uuid()])->assertForbidden();
        $this->patchJson("/api/group-conversations/$id", ['name'=>'Renamed'])->assertForbidden();
        $this->deleteJson("/api/group-conversations/$id/members/{$two->public_id}")->assertForbidden();
        $this->getJson('/api/conversations')->assertJsonCount(0, 'conversations');
    }

    public function test_only_owner_can_add_accepted_friends_and_removed_members_lose_access(): void
    {
        $one = User::factory()->create(); $two = User::factory()->create(); $three = User::factory()->create();
        $this->friend($one, $two); $this->friend($one, $three);
        $id = $this->actingAs($one, 'sanctum')->postJson('/api/group-conversations', ['name'=>'Team', 'members'=>[$two->public_id]])->json('conversation.id');
        $this->actingAs($two, 'sanctum')->postJson("/api/group-conversations/$id/members/{$three->public_id}")->assertForbidden();
        $this->actingAs($one, 'sanctum')->postJson("/api/group-conversations/$id/members/{$three->public_id}")->assertOk();
        $this->postJson("/api/group-conversations/$id/members/{$three->public_id}")->assertOk();
        $this->assertDatabaseCount('group_conversation_members', 3);
        $this->deleteJson("/api/group-conversations/$id/members/{$two->public_id}")->assertOk();
        $this->actingAs($two, 'sanctum')->getJson("/api/group-conversations/$id")->assertForbidden();
        $this->postJson("/api/group-conversations/$id/messages", ['text'=>'x', 'client_id'=>(string)Str::uuid()])->assertForbidden();
        $this->actingAs($one, 'sanctum')->deleteJson("/api/group-conversations/$id/members/{$one->public_id}")->assertOk();
        $this->assertDatabaseHas('group_conversations', ['id'=>$id, 'owner_id'=>$three->id]);
    }

    public function test_groups_cannot_bypass_friend_or_block_rules(): void
    {
        $one = User::factory()->create(); $two = User::factory()->create();
        $this->actingAs($one, 'sanctum')->postJson('/api/group-conversations', ['name'=>'Spam', 'members'=>[$two->public_id]])->assertForbidden();
        $this->friend($one, $two);
        DB::table('user_blocks')->insert(['blocker_id'=>$two->id, 'blocked_id'=>$one->id, 'created_at'=>now(), 'updated_at'=>now()]);
        $this->postJson('/api/group-conversations', ['name'=>'Spam', 'members'=>[$two->public_id]])->assertForbidden();
        $this->assertDatabaseCount('group_conversations', 0);
    }

    public function test_realtime_outage_does_not_fail_a_saved_message_or_duplicate_it_on_retry(): void
    {
        $one = User::factory()->create(); $two = User::factory()->create();
        $this->friend($one, $two);
        $id = $this->actingAs($one, 'sanctum')->postJson('/api/group-conversations', ['name'=>'Team', 'members'=>[$two->public_id]])->json('conversation.id');
        \Illuminate\Support\Facades\Event::listen(\App\Events\GroupMessageSent::class, fn () => throw new \RuntimeException('Realtime unavailable'));
        $body = ['text'=>'Still saved', 'client_id'=>(string)Str::uuid()];
        $this->postJson("/api/group-conversations/$id/messages", $body)->assertCreated()->assertJsonPath('message.text', 'Still saved');
        $this->postJson("/api/group-conversations/$id/messages", $body)->assertOk();
        $this->assertDatabaseCount('group_messages', 1);
        $this->actingAs($two, 'sanctum')->getJson("/api/group-conversations/$id")->assertJsonPath('messages.0.text', 'Still saved');
    }
}
