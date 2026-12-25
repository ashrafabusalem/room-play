<?php

namespace App\Http\Controllers\Api;

use App\Events\RoomStateChanged;
use App\Http\Controllers\Controller;
use App\Http\Resources\RoomResource;
use App\Models\{Room, RoomMember, RoomSeat, User};
use App\Services\RoomPermissions;
use Illuminate\Http\{Request, JsonResponse};
use Illuminate\Support\Facades\DB;

class RoomTypeController extends Controller
{
    public function courtroom(Request $request, Room $room): JsonResponse
    {
        abort_unless(RoomPermissions::manageGames($room, $request->user()), 403);
        $rules = ['roles'=>['required', 'array:'.implode(',', Room::COURTROOM_ROLES)]];
        foreach (Room::COURTROOM_ROLES as $role) {
            $rules['roles.'.$role] = [$role === 'claimant' ? 'sometimes' : 'present', 'nullable', 'string', 'exists:users,public_id'];
        }
        $roles = $request->validate($rules)['roles'];
        $selected = array_filter(array_values($roles), fn ($id) => $id !== null);
        abort_unless(count($selected) === count(array_unique($selected)), 422, 'Choose a different person for each role.');
        DB::transaction(function () use ($request, $room, $roles) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            abort_unless(RoomPermissions::manageGames($locked, $request->user()), 403);
            abort_if($locked->closed_at !== null || $locked->room_type !== 'courtroom', 409);
            $assignments = [];
            foreach (Room::COURTROOM_ROLES as $position=>$role) {
                if (! array_key_exists($role, $roles)) {
                    $assignments[$role] = $locked->courtroom_roles[$role] ?? null;
                    continue;
                }
                $publicId = $roles[$role];
                $person = $publicId ? User::where('public_id', $publicId)->whereNull('blocked_at')->firstOrFail() : null;
                if ($person) abort_unless(RoomMember::where(['room_id'=>$locked->id, 'user_id'=>$person->id])->exists(), 422, 'Courtroom participants must be in the room.');
                if (($locked->courtroom_roles[$role] ?? null) !== $person?->id) {
                    RoomSeat::where('room_id', $locked->id)->where('position', $position)->update(['user_id'=>null, 'mic_muted'=>true]);
                }
                $assignments[$role] = $person?->id;
            }
            $assigned = array_filter($assignments, fn ($id) => $id !== null);
            abort_unless(count($assigned) === count(array_unique($assigned)), 422, 'Choose a different person for each role.');
            $locked->update(['courtroom_roles'=>$assignments, 'state_version'=>$locked->state_version + 1]);
        }, 3);
        $room = $room->fresh();
        rescue(fn () => event(new RoomStateChanged($room)), report: true);
        return response()->json(['room'=>(new RoomResource($room))->resolve()]);
    }

    public function wedding(Request $request, Room $room): JsonResponse
    {
        $data = $request->validate(['groom_id'=>['present', 'nullable', 'string', 'exists:users,public_id'],
            'bride_id'=>['present', 'nullable', 'string', 'exists:users,public_id']]);
        abort_if($data['groom_id'] && $data['groom_id'] === $data['bride_id'], 422, 'Choose two different people.');
        DB::transaction(function () use ($request, $room, $data) {
            $locked = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            abort_unless(RoomPermissions::manageGames($locked, $request->user()), 403);
            abort_unless($locked->room_type === 'wedding', 409);
            foreach (['groom'=>1, 'bride'=>2] as $role=>$position) {
                $publicId = $data[$role.'_id'];
                $person = $publicId ? User::where('public_id', $publicId)->whereNull('blocked_at')->firstOrFail() : null;
                if ($person) abort_unless(RoomMember::where(['room_id'=>$locked->id, 'user_id'=>$person->id])->exists(), 422, 'Wedding participants must be in the room.');
                $column = 'wedding_'.$role.'_id';
                if ($locked->$column !== $person?->id) RoomSeat::where('room_id', $locked->id)->where('position', $position)->update(['user_id'=>null, 'mic_muted'=>true]);
                $locked->$column = $person?->id;
            }
            $locked->state_version++;
            $locked->save();
        }, 3);
        $room = $room->fresh();
        rescue(fn () => event(new RoomStateChanged($room)), report: true);
        return response()->json(['room'=>(new RoomResource($room))->resolve()]);
    }
}
