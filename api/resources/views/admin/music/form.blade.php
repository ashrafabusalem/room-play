@extends('admin.layout')
@section('title', $track->exists ? 'Edit track' : 'Add track')
@section('heading', $track->exists ? 'Edit music track' : 'Add music track')
@section('content')
<form class="admin-card max-w-2xl space-y-5" method="POST" enctype="multipart/form-data"
      action="{{ $track->exists ? route('admin.music-tracks.update', $track) : route('admin.music-tracks.store') }}">
    @csrf
    @if($track->exists) @method('PUT') @endif
    <label class="block">English title<input class="admin-input mt-2" name="title_en" maxlength="160" required value="{{ old('title_en', $track->title_en) }}"></label>
    <label class="block">Arabic title<input class="admin-input mt-2" name="title_ar" maxlength="160" dir="rtl" required value="{{ old('title_ar', $track->title_ar) }}"></label>
    <label class="block">Artist<input class="admin-input mt-2" name="artist" maxlength="160" value="{{ old('artist', $track->artist) }}"></label>
    <label class="block">Order<input class="admin-input mt-2" type="number" name="sort_order" min="0" max="9999" required value="{{ old('sort_order', $track->sort_order ?? 0) }}"></label>
    <label class="block">Audio file (MP3, M4A, AAC, OGG or WAV; up to 24 MB)
        <input class="admin-input mt-2" type="file" name="audio" accept="audio/*" {{ $track->exists ? '' : 'required' }}>
    </label>
    @if($track->exists)<p class="text-sm text-[#9ca3ae]">Leave the file empty to keep the current audio.</p>@endif
    <label class="flex items-start gap-3"><input type="checkbox" name="rights_confirmed" value="1" {{ old('rights_confirmed') ? 'checked' : '' }}>
        <span>I have the rights to stream this audio in Room Play. Required when adding or replacing a file.</span></label>
    <label class="flex items-center gap-3"><input type="checkbox" name="is_active" value="1" {{ old('is_active', $track->exists ? $track->is_active : true) ? 'checked' : '' }}> Available to room hosts</label>
    @if($errors->any())<div class="rounded-xl border border-red-500 p-4 text-red-200"><ul>@foreach($errors->all() as $error)<li>{{ $error }}</li>@endforeach</ul></div>@endif
    <div class="flex flex-wrap gap-3"><button class="admin-primary" type="submit">Save track</button><a class="admin-secondary" href="{{ route('admin.music-tracks.index') }}">Cancel</a></div>
</form>
@endsection
