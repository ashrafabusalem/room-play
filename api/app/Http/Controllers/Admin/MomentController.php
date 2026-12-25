<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\{AdminAudit, Moment, MomentComment};
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MomentController extends Controller
{
    public function index(Request $r)
    {
        $posts = Moment::withTrashed()->with('author')->withCount(['comments', 'reports'])
            ->when($r->boolean('reported'), fn ($q) => $q->whereHas('reports', fn ($q) => $q->whereNull('reviewed_at')))
            ->latest('id')->paginate(20)->withQueryString();
        return view('admin.moments.index', compact('posts'));
    }

    public function show(int $moment)
    {
        $post = Moment::withTrashed()->with(['author', 'reports.author'])->findOrFail($moment);
        $comments = $post->comments()->withTrashed()->with('author')->latest('id')->paginate(30);
        return view('admin.moments.show', compact('post', 'comments'));
    }

    public function update(Request $r, int $moment)
    {
        $data = $r->validate(['action' => 'required|in:hide,restore,review', 'comment_id' => 'nullable|integer']);
        DB::transaction(function () use ($r, $moment, $data) {
            $post = Moment::withTrashed()->lockForUpdate()->findOrFail($moment);
            if (!empty($data['comment_id'])) {
                abort_unless($data['action'] === 'hide', 422);
                $comment = MomentComment::where('moment_id', $post->id)->findOrFail($data['comment_id']);
                $comment->delete();
            } elseif ($data['action'] === 'review') {
                $post->reports()->update(['reviewed_at' => now()]);
            } else {
                // Never restore a post deleted by its owner.
                abort_if($post->trashed(), 409);
                $post->update(['hidden_at' => $data['action'] === 'hide' ? now() : null]);
            }
            AdminAudit::create(['admin_id' => $r->user()->id, 'action' => 'moment.'.$data['action'],
                'target_type' => Moment::class, 'target_id' => $post->id, 'metadata' => $data,
                'ip_address' => $r->ip(), 'user_agent' => $r->userAgent()]);
        });
        return back()->with('success', 'Moment moderation updated.');
    }
}
