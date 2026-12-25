<?php

namespace App\Http\Controllers\Api;

use App\Events\GroupMessageSent;
use App\Http\Controllers\Controller;
use App\Models\{FriendRequest, GroupConversation, GroupMessage, User};
use App\Services\InAppNotifier;
use Illuminate\Http\{Request, JsonResponse};
use Illuminate\Support\Facades\DB;

class GroupConversationController extends Controller
{
    public function summaries(User $user): array
    {
        return GroupConversation::whereHas('members', fn ($q) => $q->where('users.id', $user->id))
            ->withCount('members')->with(['messages'=>fn ($q) => $q->latest('id')->limit(1)])
            ->latest('updated_at')->get()->map(fn ($group) => $this->summary($group, $user))->all();
    }

    public function summary(GroupConversation $group, User $user): array
    {
        $last = $group->messages->first();
        $read = (int)DB::table('group_conversation_members')->where(['group_conversation_id'=>$group->id, 'user_id'=>$user->id])->value('last_read_message_id');
        return ['id'=>(string)$group->id, 'is_group'=>true, 'name'=>$group->name, 'owner_id'=>User::whereKey($group->owner_id)->value('public_id'),
            'member_count'=>$group->members_count ?? $group->members()->count(), 'updated_at'=>$group->updated_at?->toISOString(),
            'last_message'=>$last ? ['text'=>$last->body, 'created_at'=>$last->created_at?->toISOString()] : null,
            'unread_count'=>$group->messages()->where('id', '>', $read)->where('sender_id', '!=', $user->id)->count()];
    }

    private function authorizeMember(User $user, GroupConversation $group): void
    {
        abort_unless($group->members()->where('users.id', $user->id)->exists(), 403);
    }

    private function authorizeFriend(User $actor, User $other): void
    {
        abort_if($other->blocked_at || $other->trashed() || $actor->is($other), 422);
        $blocked = DB::table('user_blocks')->where(fn ($q) => $q->where(['blocker_id'=>$actor->id, 'blocked_id'=>$other->id])->orWhere(['blocker_id'=>$other->id, 'blocked_id'=>$actor->id]))->exists();
        abort_if($blocked, 403);
        abort_unless(FriendRequest::where('status', 'accepted')->where(fn ($q) => $q->where(['requester_id'=>$actor->id, 'addressee_id'=>$other->id])->orWhere(['requester_id'=>$other->id, 'addressee_id'=>$actor->id]))->exists(), 403, 'Only accepted friends can be added.');
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate(['name'=>['required', 'string', 'max:80'], 'members'=>['required', 'array', 'min:1', 'max:29'], 'members.*'=>['required', 'string', 'distinct', 'exists:users,public_id']]);
        abort_if(trim($data['name']) === '', 422);
        $group = DB::transaction(function () use ($request, $data) {
            $others = User::whereIn('public_id', $data['members'])->get();
            abort_unless($others->count() === count($data['members']), 422);
            foreach ($others as $other) $this->authorizeFriend($request->user(), $other);
            $ids = $others->pluck('id')->push($request->user()->id)->all();
            abort_if(DB::table('user_blocks')->whereIn('blocker_id', $ids)->whereIn('blocked_id', $ids)->exists(), 403);
            $group = GroupConversation::create(['name'=>trim($data['name']), 'owner_id'=>$request->user()->id]);
            foreach ($others->push($request->user()) as $user) {
                $group->members()->attach($user->id, ['created_at'=>now()]);
                if (!$user->is($request->user())) app(InAppNotifier::class)->send($user, 'group_added', $request->user(), ['conversation_id'=>(string)$group->id, 'group_name'=>$group->name]);
            }
            return $group;
        });
        return response()->json(['conversation'=>$this->summary($group, $request->user())], 201);
    }

    public function show(Request $request, GroupConversation $group): JsonResponse
    {
        return DB::transaction(function () use ($request, $group) {
            $group = GroupConversation::whereKey($group->id)->lockForUpdate()->firstOrFail();
            $this->authorizeMember($request->user(), $group);
            $messages = $group->messages()->with('sender')->latest('id')->limit(100)->get()->reverse()->values();
            $max = $messages->max('id') ?? 0;
            DB::table('group_conversation_members')->where(['group_conversation_id'=>$group->id, 'user_id'=>$request->user()->id])
                ->where('last_read_message_id', '<', $max)->update(['last_read_message_id'=>$max]);
            return response()->json(['conversation'=>$this->summary($group->load(['messages'=>fn ($q) => $q->latest('id')->limit(1)]), $request->user()),
                'is_owner'=>$group->owner_id === $request->user()->id,
                'members'=>$group->members->map(fn ($user) => $this->user($user))->values(),
                'messages'=>$messages->map(fn ($m) => $this->message($m))->values()]);
        });
    }

    public function send(Request $request, GroupConversation $group): JsonResponse
    {
        $data = $request->validate(['text'=>['required', 'string', 'max:1000'], 'client_id'=>['required', 'uuid']]);
        abort_if(trim($data['text']) === '', 422);
        [$message, $recipients, $created] = DB::transaction(function () use ($request, $group, $data) {
            $group = GroupConversation::whereKey($group->id)->lockForUpdate()->firstOrFail();
            $this->authorizeMember($request->user(), $group);
            $members = $group->members()->whereNull('blocked_at')->get();
            foreach ($members as $other) {
                if ($other->is($request->user())) continue;
                $blocked = DB::table('user_blocks')->where(fn ($q) => $q->where(['blocker_id'=>$request->user()->id, 'blocked_id'=>$other->id])->orWhere(['blocker_id'=>$other->id, 'blocked_id'=>$request->user()->id]))->exists();
                abort_if($blocked, 403, 'Messaging is unavailable.');
            }
            $message = GroupMessage::firstOrCreate(['group_conversation_id'=>$group->id, 'sender_id'=>$request->user()->id, 'client_id'=>$data['client_id']], ['body'=>trim($data['text'])]);
            if ($message->wasRecentlyCreated) {
                $group->touch();
                foreach ($members as $other) if (!$other->is($request->user())) app(InAppNotifier::class)->send($other, 'group_message', $request->user(), ['conversation_id'=>(string)$group->id, 'group_name'=>$group->name, 'preview'=>mb_substr($message->body, 0, 120)]);
            }
            return [$message->load('sender'), $members->pluck('public_id')->all(), $message->wasRecentlyCreated];
        }, 3);
        $payload = $this->message($message);
        // Dispatch inside the rescue. PendingBroadcast's destructor runs after
        // the rescue returns, which could report a saved message as a failure.
        if ($created) rescue(fn () => event(new GroupMessageSent((string)$group->id, $payload, $recipients)), report: true);
        return response()->json(['message'=>$payload], $created ? 201 : 200);
    }

    public function update(Request $request, GroupConversation $group): JsonResponse
    {
        $data = $request->validate(['name'=>['required', 'string', 'max:80']]);
        abort_if(trim($data['name']) === '', 422);
        DB::transaction(function () use ($request, $group, $data) {
            $group = GroupConversation::whereKey($group->id)->lockForUpdate()->firstOrFail();
            $this->authorizeMember($request->user(), $group);
            abort_unless($group->owner_id === $request->user()->id, 403);
            $group->update(['name'=>trim($data['name'])]);
        });
        return response()->json(['ok'=>true]);
    }

    public function add(Request $request, GroupConversation $group, User $user): JsonResponse
    {
        DB::transaction(function () use ($request, $group, $user) {
            $group = GroupConversation::whereKey($group->id)->lockForUpdate()->firstOrFail();
            $this->authorizeMember($request->user(), $group);
            abort_unless($group->owner_id === $request->user()->id, 403);
            $this->authorizeFriend($request->user(), $user);
            foreach ($group->members as $member) {
                $blocked = DB::table('user_blocks')->where(fn ($q) => $q->where(['blocker_id'=>$member->id, 'blocked_id'=>$user->id])->orWhere(['blocker_id'=>$user->id, 'blocked_id'=>$member->id]))->exists();
                abort_if($blocked, 403);
            }
            if ($group->members()->where('users.id', $user->id)->exists()) return;
            abort_if($group->members()->count() >= 30, 422, 'Group is full.');
            $group->members()->attach($user->id, ['created_at'=>now(), 'last_read_message_id'=>$group->messages()->max('id') ?? 0]);
            app(InAppNotifier::class)->send($user, 'group_added', $request->user(), ['conversation_id'=>(string)$group->id, 'group_name'=>$group->name]);
        });
        return response()->json(['ok'=>true]);
    }

    public function remove(Request $request, GroupConversation $group, User $user): JsonResponse
    {
        DB::transaction(function () use ($request, $group, $user) {
            $group = GroupConversation::whereKey($group->id)->lockForUpdate()->firstOrFail();
            $this->authorizeMember($request->user(), $group);
            abort_unless($user->is($request->user()) || $group->owner_id === $request->user()->id, 403);
            abort_if($user->id === $group->owner_id && !$user->is($request->user()), 403);
            $group->members()->detach($user->id);
            if ($group->members()->count() === 0) $group->delete();
            elseif ($user->id === $group->owner_id) $group->update(['owner_id'=>$group->members()->orderBy('group_conversation_members.id')->firstOrFail()->id]);
        });
        return response()->json(['ok'=>true]);
    }

    private function user(User $user): array
    {
        return ['id'=>$user->public_id, 'name'=>$user->name, 'level'=>$user->level, 'avatar_url'=>$user->avatarUrl(), 'avatar_frame'=>$user->avatarFrame()];
    }

    private function message(GroupMessage $message): array
    {
        return ['id'=>(string)$message->id, 'text'=>$message->body, 'created_at'=>$message->created_at?->toISOString(), 'sender'=>$this->user($message->sender)];
    }
}
