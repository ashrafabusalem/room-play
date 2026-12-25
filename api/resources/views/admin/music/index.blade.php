@extends('admin.layout')
@section('title', 'Room music')
@section('heading', 'Room music library')
@section('content')
<div class="admin-list-toolbar">
    <p class="text-sm text-[#9ca3ae]">Only tracks you have permission to stream should be added here.</p>
    <a class="admin-primary" href="{{ route('admin.music-tracks.create') }}">Add track</a>
</div>
<div class="admin-card overflow-x-auto p-0">
    <table class="admin-table">
        <thead class="border-b border-[#2a3140] text-xs uppercase text-[#9ca3ae]"><tr>
            <th class="p-4">Track</th><th>Arabic title</th><th>Artist</th><th>Status</th><th class="p-4 text-right">Action</th>
        </tr></thead>
        <tbody class="divide-y divide-[#202638]">
            @forelse($tracks as $track)
                <tr><td data-label="Track" class="p-4 font-semibold">{{ $track->title_en }}</td><td data-label="Arabic"><span dir="rtl">{{ $track->title_ar }}</span></td>
                    <td data-label="Artist">{{ $track->artist ?: '—' }}</td><td data-label="Status">{{ $track->is_active ? 'Active' : 'Hidden' }}</td>
                    <td data-label="Action" class="p-4 text-right"><a class="text-[#7361e9]" href="{{ route('admin.music-tracks.edit', $track) }}">Edit</a></td></tr>
            @empty
                <tr><td colspan="5" class="p-10 text-center text-[#9ca3ae]">No tracks yet. Add music you are licensed to share.</td></tr>
            @endforelse
        </tbody>
    </table>
</div>
@endsection
