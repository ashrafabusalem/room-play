<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureUserActive
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()?->blocked_at || $request->user()?->trashed()) {
            $request->user()?->tokens()->delete();

            return new JsonResponse(['message' => 'This account is unavailable.'], 403);
        }

        // Older APKs still infer presence from authenticated traffic. Newer
        // clients identify themselves and send a foreground-only heartbeat.
        if ($request->user() && $request->header('X-RoomPlay-Presence') !== 'foreground-v2') {
            \Illuminate\Support\Facades\Cache::put(
                'online:legacy:'.$request->user()->id,
                true,
                now()->addSeconds(45)
            );
        }

        return $next($request);
    }
}
