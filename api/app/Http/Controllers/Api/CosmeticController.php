<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\CosmeticInventory;
use Illuminate\Http\{Request, JsonResponse};
use Illuminate\Support\Facades\DB;

class CosmeticController extends Controller
{
    public function index(Request $request, CosmeticInventory $inventory): JsonResponse
    {
        return response()->json($inventory->summary($request->user()));
    }

    public function equip(Request $request, string $key, CosmeticInventory $inventory): JsonResponse
    {
        $user = DB::transaction(function () use ($request, $key, $inventory) {
            $user = User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
            $item = collect($inventory->summary($user)['items'])->firstWhere('key', $key);
            abort_unless($item, 404);
            abort_unless($item['available'], 422, 'This cosmetic is locked.');
            DB::table('user_cosmetics')->insertOrIgnore(['user_id'=>$user->id, 'cosmetic_key'=>$key, 'unlocked_at'=>now()]);
            $user->forceFill(['avatar_frame_key'=>$key])->save();
            return $user;
        }, 3);
        return response()->json($inventory->summary($user));
    }

    public function clear(Request $request, CosmeticInventory $inventory): JsonResponse
    {
        $request->user()->forceFill(['avatar_frame_key'=>null])->save();
        return response()->json($inventory->summary($request->user()));
    }
}
