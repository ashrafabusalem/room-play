@extends('admin.layout')
@section('title', 'Review Moment')
@section('heading', 'Review Moment')
@section('content')
<a href="{{ route('admin.moments.index') }}">← All moments</a>
<article class="admin-card p-5 mb-6" style="overflow-wrap:anywhere">
    <h2>{{ $post->author?->name ?? 'Deleted user' }} · {{ $post->created_at }}</h2>
    <p style="white-space:pre-wrap">{{ $post->caption }}</p>
    @if($post->image_path)<img src="{{ asset('storage/'.$post->image_path) }}" alt="Moment photo" style="max-width:100%;max-height:450px;border-radius:16px">@endif
    <p>{{ $post->trashed() ? 'Deleted by author' : ($post->hidden_at ? 'Hidden' : 'Visible') }}</p>
    @unless($post->trashed())
    <form method="POST" action="{{ route('admin.moments.update',$post->id) }}">@csrf @method('PATCH')
        <input type="hidden" name="action" value="{{ $post->hidden_at ? 'restore' : 'hide' }}">
        <button class="admin-primary">{{ $post->hidden_at ? 'Restore visibility' : 'Hide post' }}</button>
    </form>
    @endunless
</article>
<h2 class="text-xl mb-4">Reports</h2>
@forelse($post->reports as $report)
<div class="admin-card p-5 mb-6" style="overflow-wrap:anywhere">{{ $report->author?->name ?? 'Deleted user' }}: {{ $report->reason }} · {{ $report->reviewed_at ? 'Reviewed' : 'Pending' }}</div>
@empty <p>No reports.</p> @endforelse
<form method="POST" action="{{ route('admin.moments.update',$post->id) }}">@csrf @method('PATCH')
    <input type="hidden" name="action" value="review"><button class="admin-secondary">Mark reports reviewed</button>
</form>
<h2 class="text-xl mb-4">Comments</h2>
@foreach($comments as $comment)
<div class="admin-card p-5 mb-6" style="overflow-wrap:anywhere">
    <strong>{{ $comment->author?->name ?? 'Deleted user' }}</strong> · {{ $comment->created_at }}
    <p style="white-space:pre-wrap">{{ $comment->body }}</p>
    @if($comment->trashed())<p>Removed</p>@else
    <form method="POST" action="{{ route('admin.moments.update',$post->id) }}">@csrf @method('PATCH')
        <input type="hidden" name="action" value="hide"><input type="hidden" name="comment_id" value="{{ $comment->id }}">
        <button class="admin-danger">Remove comment</button>
    </form>@endif
</div>
@endforeach
{{ $comments->links() }}
@endsection
