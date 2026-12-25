<?php

namespace Tests\Feature;

use App\Models\{FriendRequest, Moment, MomentComment, User};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Tests\TestCase;

class MomentTest extends TestCase
{
    use RefreshDatabase;
    private function postFor(User $u, array $extra = []): Moment
    {
        return Moment::create(['user_id'=>$u->id, 'request_id'=>(string) Str::uuid(), 'caption'=>'Hello', ...$extra]);
    }

    public function test_feed_exposes_friendship_state_for_each_author(): void
    {
        [$viewer, $friend, $outgoing, $incoming, $stranger] = User::factory()->count(5)->create()->all();
        foreach ([$viewer, $friend, $outgoing, $incoming, $stranger] as $author) $this->postFor($author);
        FriendRequest::create(['requester_id' => $viewer->id, 'addressee_id' => $friend->id, 'status' => 'accepted']);
        FriendRequest::create(['requester_id' => $viewer->id, 'addressee_id' => $outgoing->id, 'status' => 'pending']);
        FriendRequest::create(['requester_id' => $incoming->id, 'addressee_id' => $viewer->id, 'status' => 'pending']);

        $posts = collect($this->actingAs($viewer)->getJson('/api/moments')->assertOk()->json('posts'))
            ->keyBy('author.id');
        $this->assertTrue($posts[$viewer->public_id]['is_mine']);
        $this->assertSame('accepted', $posts[$friend->public_id]['friendship_status']);
        $this->assertNull($posts[$friend->public_id]['friend_request_direction']);
        $this->assertSame('pending', $posts[$outgoing->public_id]['friendship_status']);
        $this->assertSame('sent', $posts[$outgoing->public_id]['friend_request_direction']);
        $this->assertSame('received', $posts[$incoming->public_id]['friend_request_direction']);
        $this->assertNull($posts[$stranger->public_id]['friendship_status']);
    }

    public function test_single_post_uses_the_same_visibility_and_payload_as_the_feed(): void
    {
        [$author, $viewer] = User::factory()->count(2)->create()->all();
        $post = $this->postFor($author);
        $url = '/api/moments/'.$post->id;
        $this->getJson($url)->assertUnauthorized();
        $this->actingAs($viewer)->getJson($url)->assertOk()
            ->assertJsonPath('post.caption', 'Hello')
            ->assertJsonPath('post.author.id', $author->public_id)
            ->assertJsonPath('post.is_mine', false);
        $this->actingAs($author)->getJson($url)->assertJsonPath('post.is_mine', true);
        $post->update(['hidden_at' => now()]);
        $this->getJson($url)->assertNotFound();
        $post->update(['hidden_at' => null]);
        $viewer->blockedUsers()->attach($author);
        $this->actingAs($viewer)->getJson($url)->assertNotFound();
        $viewer->blockedUsers()->detach($author);
        $post->delete();
        $this->getJson($url)->assertNotFound();
    }

    public function test_auth_validation_upload_and_idempotent_retry(): void
    {
        Storage::fake('public');
        $this->getJson('/api/moments')->assertUnauthorized();
        $u = User::factory()->create();
        $this->actingAs($u)->postJson('/api/moments', ['request_id'=>(string) Str::uuid()])->assertUnprocessable();
        $id = (string) Str::uuid();
        $data = ['request_id'=>$id, 'caption'=>'A photo', 'image'=>UploadedFile::fake()->createWithContent('photo.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='))];
        $first = $this->postJson('/api/moments', $data)->assertCreated();
        $this->postJson('/api/moments', $data)->assertCreated()->assertJsonPath('post.id', $first->json('post.id'));
        $this->assertDatabaseCount('moments', 1);
        Storage::disk('public')->assertExists(Moment::first()->image_path);
        $this->assertCount(1, Storage::disk('public')->files('moments'));
        $this->postJson('/api/moments', ['request_id'=>(string) Str::uuid(), 'image'=>UploadedFile::fake()->create('large.jpg',24577,'image/jpeg')])->assertUnprocessable();
        $this->postJson('/api/moments', ['request_id'=>(string) Str::uuid(), 'image'=>UploadedFile::fake()->create('bad.svg',1,'image/svg+xml')])->assertUnprocessable();
    }

    public function test_post_accepts_four_photos_and_rejects_a_fifth(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
        $files = fn (int $count) => array_map(
            fn (int $i) => UploadedFile::fake()->createWithContent("photo{$i}.png", $png),
            range(1, $count));
        $id = (string) Str::uuid();
        $response = $this->actingAs($user)->postJson('/api/moments', [
            'request_id' => $id, 'caption' => 'Four photos', 'images' => $files(4),
        ])->assertCreated()->assertJsonCount(4, 'post.image_urls');
        $this->assertCount(4, Moment::first()->image_paths);
        $this->assertCount(4, Storage::disk('public')->files('moments'));
        $this->postJson('/api/moments', [
            'request_id' => $id, 'caption' => 'Four photos', 'images' => $files(4),
        ])->assertCreated()->assertJsonPath('post.id', $response->json('post.id'));
        $this->assertCount(4, Storage::disk('public')->files('moments'));
        $this->postJson('/api/moments', [
            'request_id' => (string) Str::uuid(), 'images' => $files(5),
        ])->assertUnprocessable()->assertJsonValidationErrors('images');
    }

    public function test_comment_replies_stay_within_the_same_visible_post(): void
    {
        [$author, $visitor] = User::factory()->count(2)->create()->all();
        $post = $this->postFor($author);
        $other = $this->postFor($author);
        $url = '/api/moments/'.$post->id.'/comments';
        $this->actingAs($visitor);
        $parent = $this->postJson($url, ['body' => 'First', 'request_id' => (string) Str::uuid()])
            ->assertCreated()->json('comment.id');
        $reply = ['body' => 'Reply', 'request_id' => (string) Str::uuid(), 'parent_id' => $parent];
        $this->postJson($url, $reply)->assertCreated()
            ->assertJsonPath('comment.reply_to.id', $parent)
            ->assertJsonPath('comment.thread_root_id', $parent)
            ->assertJsonPath('comment.reply_to.body', 'First');
        $child = MomentComment::where('body', 'Reply')->firstOrFail();
        $this->postJson($url, [
            'body' => 'Nested reply', 'request_id' => (string) Str::uuid(), 'parent_id' => $child->id,
        ])->assertCreated()->assertJsonPath('comment.reply_to.id', $child->id)
            ->assertJsonPath('comment.thread_root_id', $parent);
        $this->postJson($url, $reply)->assertCreated();
        $this->assertDatabaseCount('moment_comments', 3);
        $this->getJson($url)->assertJsonPath('comments.0.thread_root_id', $parent);
        $this->postJson('/api/moments/'.$other->id.'/comments', [
            'body' => 'Wrong post', 'request_id' => (string) Str::uuid(), 'parent_id' => $parent,
        ])->assertNotFound();
        $this->deleteJson($url.'/'.$parent)->assertOk();
        $this->postJson($url, [
            'body' => 'Deleted parent', 'request_id' => (string) Str::uuid(), 'parent_id' => $parent,
        ])->assertNotFound();
    }

    public function test_only_owner_can_edit_caption_without_losing_photos(): void
    {
        [$author, $other] = User::factory()->count(2)->create()->all();
        $post = $this->postFor($author, [
            'image_path' => 'moments/first.png',
            'image_paths' => ['moments/first.png', 'moments/second.png'],
        ]);
        $url = '/api/moments/'.$post->id;
        $this->actingAs($other)->patchJson($url, ['caption' => 'Hacked'])->assertForbidden();
        $this->actingAs($author)->patchJson($url, ['caption' => '  Edited  '])
            ->assertOk()->assertJsonPath('post.caption', 'Edited')
            ->assertJsonCount(2, 'post.image_urls');
        $this->assertSame(['moments/first.png', 'moments/second.png'], $post->fresh()->image_paths);
        $this->patchJson($url, ['caption' => ''])->assertOk()->assertJsonPath('post.caption', '');
        $textPost = $this->postFor($author);
        $this->patchJson('/api/moments/'.$textPost->id, ['caption' => ' '])->assertUnprocessable();
        $this->patchJson('/api/moments/'.$textPost->id, [])->assertUnprocessable();
        $textPost->update(['hidden_at' => now()]);
        $this->patchJson('/api/moments/'.$textPost->id, ['caption' => 'No'])->assertNotFound();
        $post->delete();
        $this->patchJson($url, ['caption' => 'No'])->assertNotFound();
    }

    public function test_following_cursor_and_visibility_both_block_directions(): void
    {
        [$viewer,$author,$stranger] = User::factory()->count(3)->create()->all();
        for($i=0;$i<22;$i++) $this->postFor($author);
        $this->postFor($stranger);
        $viewer->following()->attach($author);
        $first = $this->actingAs($viewer)->getJson('/api/moments?feed=following')->assertOk()->assertJsonCount(20,'posts');
        $this->getJson('/api/moments?feed=following&before='.$first->json('next_cursor'))->assertJsonCount(2,'posts')->assertJsonPath('next_cursor',null);
        $author->blockedUsers()->attach($viewer);
        $this->getJson('/api/moments?feed=following')->assertJsonCount(0,'posts');
        $author->blockedUsers()->detach($viewer);
        $viewer->blockedUsers()->attach($author);
        $this->getJson('/api/moments')->assertJsonCount(1,'posts');
        $this->putJson('/api/moments/'.Moment::first()->id.'/like')->assertNotFound();
    }

    public function test_likes_comments_and_deletes_enforce_owner_and_retry_safety(): void
    {
        [$author,$other] = User::factory()->count(2)->create()->all();
        $post = $this->postFor($author);
        $url = '/api/moments/'.$post->id;
        $this->actingAs($other)->putJson($url.'/like')->assertOk()->assertJsonPath('post.likes_count',1);
        $this->putJson($url.'/like')->assertJsonPath('post.likes_count',1);
        $this->deleteJson($url.'/like')->assertJsonPath('post.likes_count',0);
        $body = ['body'=>'Hi!', 'request_id'=>(string) Str::uuid()];
        $comment = $this->postJson($url.'/comments',$body)->assertCreated()->json('comment.id');
        $this->postJson($url.'/comments',$body)->assertCreated();
        $this->assertDatabaseCount('moment_comments',1);
        $this->deleteJson($url)->assertForbidden();
        $this->actingAs($author)->deleteJson($url.'/comments/'.$comment)->assertForbidden();
        $this->actingAs($other)->deleteJson($url.'/comments/'.$comment)->assertOk();
        $this->getJson($url.'/comments')->assertJsonCount(0,'comments');
        $this->actingAs($author)->deleteJson($url)->assertOk();
        $this->getJson('/api/moments')->assertJsonCount(0,'posts');
    }

    public function test_hidden_deleted_blocked_authors_and_comments_are_not_visible(): void
    {
        [$viewer,$author,$commenter] = User::factory()->count(3)->create()->all();
        $p = $this->postFor($author);
        MomentComment::create(['user_id'=>$commenter->id,'moment_id'=>$p->id,'request_id'=>(string) Str::uuid(),'body'=>'Hidden by block']);
        $commenter->blockedUsers()->attach($viewer);
        $this->actingAs($viewer)->getJson('/api/moments/'.$p->id.'/comments')->assertJsonCount(0,'comments');
        $this->getJson('/api/moments')->assertJsonPath('posts.0.comments_count',0);
        $p->update(['hidden_at'=>now()]);
        $this->getJson('/api/moments')->assertJsonCount(0,'posts');
        $this->postJson('/api/moments/'.$p->id.'/comments',['body'=>'No','request_id'=>(string) Str::uuid()])->assertNotFound();
        $p->update(['hidden_at'=>null]);
        $author->forceFill(['blocked_at'=>now()])->save();
        $this->getJson('/api/moments')->assertJsonCount(0,'posts');
        $author->delete();
        $this->getJson('/api/moments')->assertJsonCount(0,'posts');
    }

    public function test_reporting_and_admin_moderation_are_authorized_and_audited(): void
    {
        [$author,$viewer] = User::factory()->count(2)->create()->all();
        $admin=User::factory()->create(['is_admin'=>true]);
        $p=$this->postFor($author);
        $this->actingAs($viewer)->postJson('/api/moments/'.$p->id.'/reports',['reason'=>'Spam'])->assertOk();
        $this->postJson('/api/moments/'.$p->id.'/reports',['reason'=>'Spam again'])->assertOk();
        $this->assertDatabaseCount('moment_reports',1);
        $this->get('/admin/moments')->assertForbidden();
        $this->patch('/admin/moments/'.$p->id,['action'=>'hide'])->assertForbidden();
        $this->actingAs($admin)->get('/admin/moments?reported=1')->assertOk()->assertSee('Hello');
        $this->get('/admin/moments/'.$p->id)->assertOk()->assertSee('Spam');
        $this->patch('/admin/moments/'.$p->id,['action'=>'hide'])->assertRedirect();
        $this->assertNotNull($p->fresh()->hidden_at);
        $this->assertDatabaseHas('admin_audits',['action'=>'moment.hide','target_id'=>$p->id]);
        $this->patch('/admin/moments/'.$p->id,['action'=>'review'])->assertRedirect();
        $this->assertNotNull($p->reports()->first()->reviewed_at);
        $this->patch('/admin/moments/'.$p->id,['action'=>'restore'])->assertRedirect();
        $this->assertNull($p->fresh()->hidden_at);
        $p->delete();
        $this->patch('/admin/moments/'.$p->id,['action'=>'restore'])->assertStatus(409);
    }
}
