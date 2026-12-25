<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
use App\Models\{Room,RoomMember,RoomChallenge,User};
use App\Services\{RoomPermissions,RoomChallenges};
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
class RoomChallengeController extends Controller {
    public function show(Request $request,Room $room) {
        abort_if($room->closed_at,404);
        abort_unless(RoomMember::where(['room_id'=>$room->id,'user_id'=>$request->user()->id])->exists(),403);
        return response()->json(['challenge'=>RoomChallenges::payload($room)]);
    }
    public function start(Request $request,Room $room) {
        abort_unless(RoomPermissions::manageGames($room,$request->user()),403);
        $data=$request->validate(['team_a'=>['required','array','min:1','max:5'],'team_b'=>['required','array','min:1','max:5'],
            'team_a.*'=>['required','string','distinct','exists:users,public_id'],'team_b.*'=>['required','string','distinct','exists:users,public_id'],
            'duration_seconds'=>['required','integer','in:60,180,300,600']]);
        abort_if(array_intersect($data['team_a'],$data['team_b']),422,'Choose different people for each team.');
        DB::transaction(function()use($request,$room,$data){
            $locked=Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            abort_unless(RoomPermissions::manageGames($locked,$request->user()),403);
            $previous=RoomChallenge::where('room_id',$room->id)->latest('id')->lockForUpdate()->first();
            abort_if($previous && !$previous->stopped_at && $previous->ends_at->gt(now()),409,'A challenge is already running.');
            $team=function($ids)use($room){$users=User::whereIn('public_id',$ids)->whereNull('blocked_at')->get();
                abort_unless($users->count()===count($ids),422);
                abort_unless(RoomMember::where('room_id',$room->id)->whereIn('user_id',$users->modelKeys())->count()===$users->count(),422,'Participants must be present.');
                return $users->modelKeys();};
            RoomChallenge::create(['room_id'=>$room->id,'team_a'=>$team($data['team_a']),'team_b'=>$team($data['team_b']),'ends_at'=>now()->addSeconds($data['duration_seconds'])]);
        });
        return response()->json(['challenge'=>RoomChallenges::payload($room)],201);
    }
    public function stop(Request $request,Room $room) {
        abort_unless(RoomPermissions::manageGames($room,$request->user()),403);
        $data=$request->validate(['challenge_id'=>['required','integer']]);
        DB::transaction(function()use($request,$room,$data){
            $locked=Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            abort_unless(RoomPermissions::manageGames($locked,$request->user()),403);
            $challenge=RoomChallenge::where('room_id',$room->id)->latest('id')->lockForUpdate()->firstOrFail();
            abort_unless($challenge->id===(int)$data['challenge_id'],409);
            if(!$challenge->stopped_at) $challenge->update(['stopped_at'=>now()]);
        });
        return response()->json(['challenge'=>RoomChallenges::payload($room)]);
    }
}
