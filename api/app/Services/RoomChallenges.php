<?php
namespace App\Services;
use App\Models\{Room,RoomChallenge,RoomGift,User};
class RoomChallenges {
    // Called within the gift's existing transaction, only for a newly-created gift.
    public static function score(RoomGift $gift): void {
        if ($gift->sender_id === $gift->recipient_id) return;
        $challenge = RoomChallenge::where('room_id',$gift->room_id)->latest('id')->lockForUpdate()->first();
        if (!$challenge || $challenge->stopped_at || $challenge->ends_at->lte(now()) || $gift->created_at->lt($challenge->created_at)) return;
        $column = in_array($gift->recipient_id,$challenge->team_a,true) ? 'score_a' : (in_array($gift->recipient_id,$challenge->team_b,true) ? 'score_b' : null);
        if ($column) $challenge->increment($column,$gift->price);
    }
    public static function payload(Room $room): ?array {
        $challenge = RoomChallenge::where('room_id',$room->id)->latest('id')->first();
        if (!$challenge) return null;
        $people=User::whereIn('id',[...$challenge->team_a,...$challenge->team_b])->get()->keyBy('id');
        $team=fn($ids)=>collect($ids)->map(fn($id)=>$people->get($id))->filter()->map(fn($user)=>['id'=>$user->public_id,'name'=>$user->name,'avatar_url'=>$user->avatarUrl()])->values()->all();
        return ['id'=>(string)$challenge->id,'team_a'=>$team($challenge->team_a),'team_b'=>$team($challenge->team_b),
            'score_a'=>$challenge->score_a,'score_b'=>$challenge->score_b,'remaining_ms'=>$challenge->stopped_at ? 0 : max(0,now()->diffInMilliseconds($challenge->ends_at,false)),
            'active'=>!$challenge->stopped_at && $challenge->ends_at->gt(now())];
    }
}
