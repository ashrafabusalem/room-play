<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\{Moment, MomentComment, MomentReport, User};
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB, File, Storage};
use Illuminate\Support\Str;

class MomentController extends Controller
{
    // Apply both directions of blocking to posts AND comment authors.
    private function authors(Request $r)
    {
        $id = $r->user()->id;
        return User::whereNull('blocked_at')
            ->whereNotIn('id', DB::table('user_blocks')->select('blocked_id')->where('blocker_id', $id))
            ->whereNotIn('id', DB::table('user_blocks')->select('blocker_id')->where('blocked_id', $id));
    }

    private function visible(Request $r)
    {
        return Moment::whereNull('hidden_at')->whereIn('user_id', $this->authors($r)->select('id'));
    }

    private function author(User $u): array
    {
        return ['id' => $u->public_id, 'name' => $u->name, 'avatar_url' => $u->avatarUrl(), 'avatar_frame' => $u->avatarFrame(), 'level' => $u->level];
    }

    private function payload(Moment $m, Request $r, ?array $friendships = null): array
    {
        $paths = $m->image_paths ?: ($m->image_path ? [$m->image_path] : []);
        $friendship = $friendships === null
            ? DB::table('friend_requests')->where(fn ($q) => $q
                ->where(['requester_id' => $r->user()->id, 'addressee_id' => $m->user_id])
                ->orWhere(['requester_id' => $m->user_id, 'addressee_id' => $r->user()->id]))->first()
            : ($friendships[$m->user_id] ?? null);
        return ['id' => $m->id, 'author' => $this->author($m->author), 'caption' => $m->caption ?? '',
            'image_url' => $m->image_path ? asset('storage/'.$m->image_path) : null,
            'image_urls' => collect($paths)->map(fn ($path) => asset('storage/'.$path))->values()->all(),
            'created_at' => $m->created_at->toIso8601String(), 'is_mine' => $m->user_id === $r->user()->id,
            'friendship_status' => $friendship?->status,
            'friend_request_direction' => $friendship?->status === 'pending'
                ? ($friendship->requester_id === $r->user()->id ? 'sent' : 'received') : null,
            'liked' => $m->likes()->where('users.id', $r->user()->id)->exists(),
            'likes_count' => $m->likes()->count(),
            'comments_count' => $m->comments()->whereIn('user_id', $this->authors($r)->select('id'))->count()];
    }

    public function index(Request $r)
    {
        $data = $r->validate(['feed' => 'nullable|in:explore,following', 'before' => 'nullable|integer|min:1',
            'user' => 'nullable|string|max:12']);
        $q = $this->visible($r)->with('author');
        if (isset($data['user'])) {
            $q->whereHas('author', fn ($author) => $author->where('public_id', $data['user']));
        }
        if (($data['feed'] ?? '') === 'following') {
            $q->whereIn('user_id', DB::table('user_follows')->select('followed_id')->where('follower_id', $r->user()->id));
        }
        if (isset($data['before'])) $q->where('id', '<', $data['before']);
        $rows = $q->orderByDesc('id')->limit(21)->get();
        $page = $rows->take(20);
        $authorIds = $page->pluck('user_id')->unique()->all();
        $friendships = DB::table('friend_requests')->where(fn ($q) => $q
            ->where('requester_id', $r->user()->id)->whereIn('addressee_id', $authorIds)
            ->orWhere(fn ($q) => $q->where('addressee_id', $r->user()->id)->whereIn('requester_id', $authorIds)))
            ->get()->keyBy(fn ($row) => $row->requester_id === $r->user()->id ? $row->addressee_id : $row->requester_id)->all();
        return response()->json(['posts' => $page->map(fn ($m) => $this->payload($m, $r, $friendships))->values(),
            'next_cursor' => $rows->count() > 20 ? $page->last()->id : null]);
    }

    public function store(Request $r)
    {
        $data = $r->validate(['request_id' => 'required|uuid', 'caption' => 'nullable|string|max:2000',
            'image' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:24576|dimensions:max_width=6000,max_height=6000',
            'images' => 'nullable|array|max:4',
            'images.*' => 'required|image|mimes:jpg,jpeg,png,webp|max:24576|dimensions:max_width=6000,max_height=6000']);
        abort_if($r->hasFile('image') && $r->hasFile('images'), 422);
        abort_unless(trim($data['caption'] ?? '') !== '' || $r->hasFile('image') || $r->hasFile('images'), 422);
        $paths = [];
        try {
            $post = DB::transaction(function () use ($r, $data, &$paths) {
                // Serialize retries per author: a timed-out upload must never create two posts.
                User::whereKey($r->user()->id)->lockForUpdate()->firstOrFail();
                $existing = Moment::withTrashed()->where('user_id', $r->user()->id)->where('request_id', $data['request_id'])->first();
                if ($existing) { abort_if($existing->trashed() || $existing->hidden_at, 409); return $existing; }
                $images = $r->file('images') ?: ($r->file('image') ? [$r->file('image')] : []);
                foreach ($images as $image) {
                    $path = 'moments/'.Str::uuid().'.'.$image->extension();
                    $dest = Storage::disk('public')->path($path);
                    File::ensureDirectoryExists(dirname($dest), 0775);
                    $paths[] = $path;
                    if (!File::copy($image->getRealPath(), $dest) || File::size($dest) !== $image->getSize()) {
                        throw new \RuntimeException('Image copy failed');
                    }
                }
                return Moment::create(['user_id' => $r->user()->id, 'request_id' => $data['request_id'],
                    'caption' => trim($data['caption'] ?? ''), 'image_path' => $paths[0] ?? null,
                    'image_paths' => $paths ?: null]);
            });
        } catch (\Throwable $e) {
            if ($paths) Storage::disk('public')->delete($paths);
            throw $e;
        }
        return response()->json(['post' => $this->payload($post, $r)], 201);
    }

    public function show(Request $r, int $moment)
    {
        $post = $this->visible($r)->with('author')->findOrFail($moment);
        return response()->json(['post' => $this->payload($post, $r)]);
    }

    public function destroy(Request $r, int $moment)
    {
        $post = Moment::findOrFail($moment);
        abort_unless($post->user_id === $r->user()->id, 403);
        $post->delete(); // Retain the evidence for moderation; excluded from all feeds.
        return response()->json(['ok' => true]);
    }

    public function update(Request $r, int $moment)
    {
        $post = Moment::findOrFail($moment);
        abort_unless($post->user_id === $r->user()->id, 403);
        abort_if($post->hidden_at !== null, 404);
        $data = $r->validate(['caption' => 'present|nullable|string|max:2000']);
        $caption = trim($data['caption'] ?? '');
        abort_if($caption === '' && !$post->image_path && empty($post->image_paths), 422);
        $post->update(['caption' => $caption]);
        return response()->json(['post' => $this->payload($post->fresh(), $r)]);
    }

    public function like(Request $r, int $moment)
    {
        $m = $this->visible($r)->findOrFail($moment);
        if ($r->isMethod('delete')) {
            DB::table('moment_likes')->where('moment_id', $m->id)->where('user_id', $r->user()->id)->delete();
        } else {
            DB::table('moment_likes')->insertOrIgnore(['moment_id' => $m->id, 'user_id' => $r->user()->id]);
        }
        return response()->json(['post' => $this->payload($m, $r)]);
    }

    private function commentPayload(MomentComment $c, Request $r): array
    {
        $parent = $c->parent;
        // Keep the actual reply target for the label, but identify the original
        // top-level comment so clients can render only one level of indentation.
        $root = $c;
        $visited = [];
        while ($root->parent_id !== null && count($visited) < 16 && !isset($visited[$root->id])) {
            $visited[$root->id] = true;
            $ancestor = MomentComment::withTrashed()->find($root->parent_id);
            if (!$ancestor || $ancestor->moment_id !== $c->moment_id) break;
            $root = $ancestor;
        }
        $reply = $parent && !$parent->trashed() && $this->authors($r)->whereKey($parent->user_id)->exists()
            ? ['id' => $parent->id, 'author' => $this->author($parent->author), 'body' => $parent->body]
            : null;
        return ['id' => $c->id, 'author' => $this->author($c->author), 'body' => $c->body,
            'reply_to' => $reply, 'thread_root_id' => $root->id,
            'is_mine' => $c->user_id === $r->user()->id, 'created_at' => $c->created_at->toIso8601String()];
    }

    public function comments(Request $r, int $moment)
    {
        $m = $this->visible($r)->findOrFail($moment);
        $data = $r->validate(['before' => 'nullable|integer|min:1']);
        $q = $m->comments()->with(['author', 'parent.author'])->whereIn('user_id', $this->authors($r)->select('id'));
        if (isset($data['before'])) $q->where('id', '<', $data['before']);
        $rows = $q->orderByDesc('id')->limit(31)->get();
        return response()->json(['comments' => $rows->take(30)->map(fn ($c) => $this->commentPayload($c, $r))->values(),
            'next_cursor' => $rows->count() > 30 ? $rows[29]->id : null]);
    }

    public function comment(Request $r, int $moment)
    {
        $this->visible($r)->findOrFail($moment);
        $data = $r->validate(['body' => 'required|string|max:1000', 'request_id' => 'required|uuid',
            'parent_id' => 'nullable|integer|exists:moment_comments,id']);
        if (isset($data['parent_id'])) {
            $parent = MomentComment::where('moment_id', $moment)->whereIn('user_id', $this->authors($r)->select('id'))
                ->findOrFail($data['parent_id']);
            abort_if($parent->trashed(), 404);
        }
        $c = DB::transaction(function () use ($r, $data, $moment) {
            User::whereKey($r->user()->id)->lockForUpdate()->firstOrFail();
            $c = MomentComment::withTrashed()->firstOrCreate(['user_id' => $r->user()->id, 'request_id' => $data['request_id']],
                ['moment_id' => $moment, 'body' => $data['body'], 'parent_id' => $data['parent_id'] ?? null]);
            abort_if($c->trashed() || $c->moment_id !== $moment || $c->parent_id !== ($data['parent_id'] ?? null), 409);
            return $c;
        });
        return response()->json(['comment' => $this->commentPayload($c, $r)], 201);
    }

    public function deleteComment(Request $r, int $moment, int $comment)
    {
        $this->visible($r)->findOrFail($moment);
        $c = MomentComment::where('moment_id', $moment)->findOrFail($comment);
        abort_unless($c->user_id === $r->user()->id, 403);
        $c->delete();
        return response()->json(['ok' => true]);
    }

    public function report(Request $r, int $moment)
    {
        $this->visible($r)->findOrFail($moment);
        $data = $r->validate(['reason' => 'required|string|max:500']);
        MomentReport::firstOrCreate(['moment_id' => $moment, 'user_id' => $r->user()->id], ['reason' => $data['reason']]);
        return response()->json(['ok' => true]);
    }
}
