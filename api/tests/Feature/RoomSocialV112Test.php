<?php
namespace Tests\Feature;
use App\Models\{User,Room,RoomMember,RoomSeat,RoomMessage,FriendRequest,Gift,RoomChallenge};
use App\Services\GiftService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\{Cache,Event};
use Tests\TestCase;
class RoomSocialV112Test extends TestCase {
    use RefreshDatabase;
    private function setupRoom(): array {
        Event::fake([\App\Events\RoomStateChanged::class,\App\Events\RoomMessageSent::class,\App\Events\RoomMusicChanged::class]); Cache::flush();
        $this->withHeaders(['X-RoomPlay-Presence'=>'foreground-v2']);
        [$owner,$guest,$other]=User::factory()->count(3)->create()->all();
        $room=Room::create(['name'=>'Social room','host_user_id'=>$owner->id]);
        foreach([$owner,$guest,$other] as $user) RoomMember::create(['room_id'=>$room->id,'user_id'=>$user->id,'role'=>$user->is($owner)?'host':'member','last_seen_at'=>now()]);
        foreach(range(1,4) as $p) RoomSeat::create(['room_id'=>$room->id,'position'=>$p]);
        return [$room,$owner,$guest,$other,"/api/rooms/{$room->public_id}"];
    }
    public function test_online_privacy_applies_to_friends_cards_and_active_discovery(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        foreach([$guest,$other] as $friend)FriendRequest::create(['requester_id'=>$owner->id,'addressee_id'=>$friend->id,'status'=>'accepted','responded_at'=>now()]);
        Cache::put('online:foreground:'.$guest->id,true,30);
        Cache::put('online:legacy:'.$guest->id,true,30);
        $this->actingAs($owner)->getJson('/api/friends')->assertJsonPath('friends.0.id',$guest->public_id)->assertJsonPath('friends.0.is_online',true);
        $this->actingAs($guest)->patchJson('/api/profile',['show_online_status'=>false])->assertOk()->assertJsonPath('user.show_online_status',false);
        $this->actingAs($owner)->getJson('/api/friends')->assertJsonMissing(['is_online'=>true])->assertJsonMissing(['room_id'=>$room->public_id]);
        $this->getJson("/api/profiles/{$guest->public_id}")->assertJsonPath('profile.is_online',false)->assertJsonPath('profile.show_online_status',null);
        $this->getJson("$url")->assertJsonFragment(['id'=>$guest->public_id,'name'=>$guest->name,'is_online'=>false,'is_host'=>false,'is_moderator'=>false,'mic_locked'=>false,'level'=>1,'avatar_url'=>null,'avatar_frame'=>null]);
        $this->actingAs($guest)->patchJson('/api/profile',['show_online_status'=>'everyone'])->assertUnprocessable();
        $this->patchJson('/api/profile',['show_online_status'=>true])->assertOk();
        $this->actingAs($owner)->getJson("/api/profiles/{$guest->public_id}")->assertJsonPath('profile.is_online',true);
        $this->travel(31)->seconds();
        $this->getJson('/api/friends')->assertJsonMissing(['is_online'=>true]);
    }
    public function test_owner_can_take_locked_seat_but_visitor_cannot(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        $this->actingAs($owner)->patchJson("$url/seats/1/lock",['locked'=>true])->assertOk();
        $this->actingAs($guest)->putJson("$url/seats/1")->assertForbidden();
        $this->actingAs($owner)->putJson("$url/seats/1")->assertOk()->assertJsonPath('room.seats.0.is_locked',true)->assertJsonPath('room.seats.0.user.id',$owner->public_id);
    }
    public function test_empty_seat_microphone_lock_stays_on_that_seat(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        $this->actingAs($guest)->patchJson("$url/seats/1/microphone-lock",['locked'=>true])->assertForbidden();
        $this->actingAs($owner)->patchJson("$url/seats/1/microphone-lock",['locked'=>true])->assertOk();
        $this->actingAs($guest)->putJson("$url/seats/1")->assertOk()->assertJsonPath('room.seats.0.user.mic_locked',true);
        $this->patchJson("$url/microphone",['muted'=>false])->assertForbidden();
        $this->putJson("$url/seats/2")->assertOk()->assertJsonPath('room.seats.1.user.mic_locked',false);
        $this->patchJson("$url/microphone",['muted'=>false])->assertOk();
        $this->actingAs($other)->putJson("$url/seats/1")->assertOk()->assertJsonPath('room.seats.0.user.mic_locked',true);
    }
    public function test_room_entry_cursor_hides_history_without_losing_later_messages(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        $old=RoomMessage::create(['room_id'=>$room->id,'user_id'=>$owner->id,'body'=>'Old']);
        $cursor=$this->actingAs($guest)->postJson("$url/join")->assertOk()->json('chat_after_id');
        $this->assertEquals($old->id,$cursor);
        $this->getJson("$url/messages?after_id=$cursor")->assertJsonCount(0,'messages');
        $this->actingAs($other)->postJson("$url/messages",['text'=>'New'])->assertCreated();
        $this->actingAs($guest)->getJson("$url/messages?after_id=$cursor")->assertJsonCount(1,'messages')->assertJsonPath('messages.0.text','New');
        $this->getJson("$url/messages?after_id=-1")->assertUnprocessable();
    }
    public function test_own_room_cannot_be_followed(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        $this->actingAs($owner)->putJson("$url/favorite")->assertUnprocessable();
        $this->actingAs($guest)->putJson("$url/favorite")->assertOk();
        $this->getJson('/api/favorite-rooms')->assertJsonCount(1,'data');
    }
    public function test_reactions_require_a_seat_and_expire_and_do_not_transfer_to_next_occupant(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        $this->actingAs($guest)->postJson("$url/seat-reaction",['emoji'=>'😂'])->assertStatus(409);
        $this->putJson("$url/seats/1")->assertOk();
        $this->postJson("$url/seat-reaction",['emoji'=>'😂'])->assertOk()->assertJsonPath('room.seats.0.reaction.emoji','😂');
        $this->postJson("$url/seat-reaction",['emoji'=>'invalid'])->assertUnprocessable();
        $this->deleteJson("$url/seat")->assertOk();
        $this->actingAs($other)->putJson("$url/seats/1")->assertOk()->assertJsonPath('room.seats.0.reaction',null);
        $this->postJson("$url/seat-reaction",['emoji'=>'🔥'])->assertOk();
        $this->travel(6)->seconds();
        $this->getJson($url)->assertJsonPath('room.seats.0.reaction',null);
    }
    public function test_moderator_can_control_music_and_a_regular_member_cannot(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        RoomMember::where(['room_id'=>$room->id,'user_id'=>$guest->id])->update(['role'=>'moderator']);
        $this->actingAs($other)->putJson("$url/music",['source'=>'youtube','youtube_url'=>'https://youtu.be/abcdefghijk'])->assertForbidden();
        $this->actingAs($guest)->putJson("$url/music",['source'=>'youtube','youtube_url'=>'https://youtu.be/abcdefghijk'])->assertOk()->assertJsonPath('room.music.playing',true);
        $this->patchJson("$url/music",['action'=>'pause'])->assertOk()->assertJsonPath('room.music.playing',false);
        RoomMember::where(['room_id'=>$room->id,'user_id'=>$guest->id])->update(['role'=>'member']);
        $this->patchJson("$url/music",['action'=>'resume'])->assertForbidden();
        $this->actingAs($owner)->patchJson("$url/music",['action'=>'stop'])->assertOk()->assertJsonPath('room.music',null);
    }
    public function test_team_scores_are_transactional_ignore_self_gifts_retries_and_expired_challenges(): void {
        [$room,$owner,$guest,$other,$url]=$this->setupRoom();
        $payload=['team_a'=>[$guest->public_id],'team_b'=>[$other->public_id],'duration_seconds'=>60];
        $this->actingAs($guest)->postJson("$url/challenge",$payload)->assertForbidden();
        $this->actingAs($owner)->postJson("$url/challenge",[...$payload,'team_b'=>[$guest->public_id]])->assertUnprocessable();
        $this->postJson("$url/challenge",$payload)->assertCreated()->assertJsonPath('challenge.score_a',0);
        $this->postJson("$url/challenge",$payload)->assertStatus(409);
        $owner->wallet()->update(['balance'=>100]);$guest->wallet()->update(['balance'=>100]);
        $gift=Gift::create(['name_en'=>'Rose','name_ar'=>'وردة','emoji'=>'🌹','price'=>10,'is_active'=>true]);
        app(GiftService::class)->send($room,$gift,$owner,$guest,'one');
        app(GiftService::class)->send($room,$gift,$owner,$guest,'one');
        app(GiftService::class)->send($room,$gift,$guest,$guest,'self');
        $this->getJson("$url/challenge")->assertJsonPath('challenge.score_a',10)->assertJsonPath('challenge.score_b',0);
        $this->assertEquals(90,$owner->wallet()->value('balance'));
        $this->assertEquals(110,$guest->wallet()->value('balance'));
        $this->travel(61)->seconds();
        app(GiftService::class)->send($room,$gift,$owner,$guest,'late');
        $this->getJson("$url/challenge")->assertJsonPath('challenge.active',false)->assertJsonPath('challenge.score_a',10);
        $this->postJson("$url/challenge",$payload)->assertCreated();
        $id=RoomChallenge::latest('id')->value('id');
        $this->deleteJson("$url/challenge?challenge_id=".($id-1))->assertStatus(409);
        $this->deleteJson("$url/challenge?challenge_id=$id")->assertOk()->assertJsonPath('challenge.active',false);
    }
}
