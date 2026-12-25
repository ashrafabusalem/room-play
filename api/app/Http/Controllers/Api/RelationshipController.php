<?php

namespace App\Http\Controllers\Api;

use App\Events\RelationshipRequestArrived;
use App\Http\Controllers\Controller;
use App\Models\ProfileRelationship;
use App\Models\User;
use App\Services\InAppNotifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class RelationshipController extends Controller
{
    private const TYPES = ['dating', 'engaged', 'married', 'brotherhood'];
    private const ROMANTIC = ['dating', 'engaged', 'married'];

    public function pending(Request $request): JsonResponse
    {
        $viewer = $request->user();
        $relationships = ProfileRelationship::query()
            ->where(function ($query) use ($viewer) {
                $query->where(fn ($query) => $query->where('status', 'pending')
                    ->where('requested_by_id', '!=', $viewer->id))
                    ->orWhere(fn ($query) => $query->where('status', 'accepted')
                        ->whereNotNull('pending_type')
                        ->where('change_requested_by_id', '!=', $viewer->id));
            })
            ->where(fn ($query) => $query->where('user_low_id', $viewer->id)
                ->orWhere('user_high_id', $viewer->id))
            ->with(['lowerUser', 'higherUser'])
            ->latest('updated_at')->limit(50)->get()
            ->filter(function ($relationship) use ($viewer) {
                $partner = $relationship->partner($viewer);
                return ! $partner->trashed() && ! $partner->blocked_at
                    && ! $this->blockedEitherWay($viewer, $partner);
            })
            ->take(20)
            ->map(fn ($relationship) => $this->payload($relationship, $viewer))
            ->values();

        return response()->json(['relationships' => $relationships]);
    }

    public function request(Request $request, User $user): JsonResponse
    {
        $viewer = $request->user();
        $data = $request->validate(['type' => ['required', Rule::in(self::TYPES)]]);
        abort_if($viewer->is($user), 422, 'Choose another profile.');
        abort_if($user->blocked_at || $this->blockedEitherWay($viewer, $user), 403, 'This profile is unavailable.');

        $relationship = DB::transaction(function () use ($viewer, $user, $data) {
            $this->lockUsers($viewer, $user);
            [$low, $high] = [min($viewer->id, $user->id), max($viewer->id, $user->id)];
            $relationship = ProfileRelationship::where('user_low_id', $low)
                ->where('user_high_id', $high)->lockForUpdate()->first();

            if ($relationship?->status === 'accepted') {
                abort_if($relationship->pending_type !== null || $relationship->type === $data['type'], 409,
                    'This connection already exists or has a pending change.');
                if (in_array($data['type'], self::ROMANTIC, true)) {
                    $this->assertRomanticAvailable($viewer, $user, $relationship->id);
                }
                $relationship->forceFill([
                    'pending_type' => $data['type'], 'change_requested_by_id' => $viewer->id,
                ])->save();

                return $relationship;
            }

            abort_if($relationship?->status === 'pending', 409, 'A request is already pending.');
            abort_if($relationship && $relationship->updated_at->gt(now()->subDay()), 409,
                'Please wait before sending another request.');
            if (in_array($data['type'], self::ROMANTIC, true)) {
                $this->assertRomanticAvailable($viewer, $user, $relationship?->id);
            }

            $attributes = [
                'requested_by_id' => $viewer->id, 'type' => $data['type'],
                'status' => 'pending', 'pending_type' => null,
                'change_requested_by_id' => null, 'accepted_at' => null,
                'ended_at' => null,
            ];
            if ($relationship) {
                $relationship->forceFill($attributes)->save();
                return $relationship;
            }

            return ProfileRelationship::create([
                'user_low_id' => $low, 'user_high_id' => $high, ...$attributes,
            ]);
        });

        app(InAppNotifier::class)->send($user,
            $relationship->status === 'accepted' ? 'relationship_change' : 'relationship_request',
            $viewer, ['relationship_id' => $relationship->id, 'type' => $data['type']]);
        try {
            RelationshipRequestArrived::dispatch($user->public_id, $relationship->id);
        } catch (\Throwable $exception) {
            report($exception); // Polling still delivers the request if Reverb is unavailable.
        }

        return response()->json(['relationship' => $this->payload($relationship, $viewer)], 201);
    }

    public function respond(Request $request, ProfileRelationship $relationship): JsonResponse
    {
        $viewer = $request->user();
        $data = $request->validate(['action' => ['required', Rule::in(['accept', 'decline', 'end', 'cancel_change'])]]);
        abort_unless($relationship->includes($viewer), 403);

        $relationship = DB::transaction(function () use ($relationship, $viewer, $data) {
            $this->lockUsers($viewer, $relationship->partner($viewer));
            $relationship = ProfileRelationship::whereKey($relationship->id)->lockForUpdate()->firstOrFail();
            $partner = $relationship->partner($viewer);
            if ($data['action'] !== 'end') {
                abort_if($partner->trashed() || $partner->blocked_at || $this->blockedEitherWay($viewer, $partner), 403, 'This profile is unavailable.');
            }

            switch ($data['action']) {
                case 'accept':
                    if ($relationship->status === 'pending') {
                        abort_if($relationship->requested_by_id === $viewer->id, 403);
                        if (in_array($relationship->type, self::ROMANTIC, true)) {
                            $this->assertRomanticAvailable($viewer, $partner, $relationship->id);
                        }
                        $relationship->forceFill(['status' => 'accepted', 'accepted_at' => now()])->save();
                    } else {
                        abort_unless($relationship->status === 'accepted' && $relationship->pending_type !== null, 409);
                        abort_if($relationship->change_requested_by_id === $viewer->id, 403);
                        if (in_array($relationship->pending_type, self::ROMANTIC, true)) {
                            $this->assertRomanticAvailable($viewer, $partner, $relationship->id);
                        }
                        $relationship->forceFill([
                            'type' => $relationship->pending_type,
                            'pending_type' => null, 'change_requested_by_id' => null,
                        ])->save();
                    }
                    break;
                case 'decline':
                    if ($relationship->status === 'pending') {
                        abort_if($relationship->requested_by_id === $viewer->id, 403);
                        $relationship->forceFill(['status' => 'declined', 'ended_at' => now()])->save();
                    } else {
                        abort_unless($relationship->status === 'accepted' && $relationship->pending_type !== null, 409);
                        abort_if($relationship->change_requested_by_id === $viewer->id, 403);
                        $relationship->forceFill(['pending_type' => null, 'change_requested_by_id' => null])->save();
                    }
                    break;
                case 'cancel_change':
                    abort_unless($relationship->status === 'accepted' && $relationship->pending_type !== null
                        && $relationship->change_requested_by_id === $viewer->id, 403);
                    $relationship->forceFill(['pending_type' => null, 'change_requested_by_id' => null])->save();
                    break;
                case 'end':
                    abort_unless(in_array($relationship->status, ['pending', 'accepted'], true), 409);
                    $relationship->forceFill([
                        'status' => 'ended', 'pending_type' => null,
                        'change_requested_by_id' => null, 'ended_at' => now(),
                    ])->save();
                    break;
            }

            return $relationship;
        });

        if (in_array($data['action'], ['accept', 'decline', 'end'], true)) {
            app(InAppNotifier::class)->send($relationship->partner($viewer),
                'relationship_'.$data['action'], $viewer,
                ['relationship_id' => $relationship->id, 'type' => $relationship->type]);
        }

        return response()->json(['relationship' => $this->payload($relationship, $viewer)]);
    }

    private function lockUsers(User $one, User $two): void
    {
        User::whereIn('id', [$one->id, $two->id])->orderBy('id')->lockForUpdate()->get();
    }

    private function assertRomanticAvailable(User $one, User $two, ?int $exceptId): void
    {
        $taken = ProfileRelationship::query()->where('status', 'accepted')
            ->whereIn('type', self::ROMANTIC)
            ->when($exceptId, fn ($query) => $query->whereKeyNot($exceptId))
            ->where(fn ($query) => $query->whereIn('user_low_id', [$one->id, $two->id])
                ->orWhereIn('user_high_id', [$one->id, $two->id]))->exists();
        abort_if($taken, 409, 'One profile already has a romantic connection.');
    }

    private function blockedEitherWay(User $one, User $two): bool
    {
        return DB::table('user_blocks')->where(fn ($query) => $query
            ->where(['blocker_id' => $one->id, 'blocked_id' => $two->id])
            ->orWhere(['blocker_id' => $two->id, 'blocked_id' => $one->id]))->exists();
    }

    private function payload(ProfileRelationship $relationship, User $viewer): array
    {
        $relationship->load(['lowerUser', 'higherUser']);
        $partner = $relationship->partner($viewer);

        return [
            'id' => $relationship->id, 'type' => $relationship->type,
            'status' => $relationship->status, 'pending_type' => $relationship->pending_type,
            'requested_by_me' => $relationship->requested_by_id === $viewer->id,
            'change_requested_by_me' => $relationship->change_requested_by_id === $viewer->id,
            'partner' => ['id' => $partner->public_id, 'name' => $partner->name,
                'avatar_url' => $partner->avatarUrl(), 'level' => $partner->level],
        ];
    }
}
