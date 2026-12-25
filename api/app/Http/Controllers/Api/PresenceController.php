<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

class PresenceController extends Controller
{
    public function heartbeat(Request $request): JsonResponse
    {
        // Only the foreground app calls this route. Ordinary API traffic must
        // not keep a backgrounded account looking online.
        Cache::put('online:foreground:'.$request->user()->id, true, now()->addSeconds(30));

        return response()->json(['ok' => true]);
    }
}
