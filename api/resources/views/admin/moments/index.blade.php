@extends('admin.layout')
@section('title', 'Moments')
@section('heading', 'Moments moderation')
@section('content')
<div class="mb-6"><a class="admin-secondary" href="{{ route('admin.moments.index') }}">All posts</a> · <a class="admin-secondary" href="{{ route('admin.moments.index', ['reported'=>1]) }}">Pending reports</a></div>
@forelse($posts as $post)
<article class="admin-card p-5 mb-6" style="display:flex;gap:20px;align-items:center">
    @if($post->image_path)<img src="{{ asset('storage/'.$post->image_path) }}" alt="Moment photo" style="width:100px;height:100px;object-fit:cover;border-radius:12px">@endif
    <div style="min-width:0;overflow-wrap:anywhere">
        <strong>{{ $post->author?->name ?? 'Deleted user' }}</strong> · {{ $post->created_at }}
        <p>{{ Str::limit($post->caption, 180) }}</p>
        <p>{{ $post->trashed() ? 'Deleted by author' : ($post->hidden_at ? 'Hidden' : 'Visible') }} · {{ $post->comments_count }} comments · {{ $post->reports_count }} reports</p>
        <a class="admin-secondary" href="{{ route('admin.moments.show', $post->id) }}">Review post & comments →</a>
    </div>
</article>
@empty <p>No moments found.</p> @endforelse
{{ $posts->links() }}
@endsection
