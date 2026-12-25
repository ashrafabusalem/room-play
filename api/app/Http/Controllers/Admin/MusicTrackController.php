<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AdminAudit;
use App\Models\RoomMusicTrack;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\View\View;

class MusicTrackController extends Controller
{
    public function index(): View
    {
        return view('admin.music.index', [
            'tracks' => RoomMusicTrack::orderBy('sort_order')->orderBy('id')->get(),
        ]);
    }

    public function create(): View
    {
        return view('admin.music.form', ['track' => new RoomMusicTrack]);
    }

    public function edit(RoomMusicTrack $musicTrack): View
    {
        return view('admin.music.form', ['track' => $musicTrack]);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $this->validated($request, true);
        $data['file_path'] = $request->file('audio')->store('room-music', 'public');
        $track = RoomMusicTrack::create($data);
        $this->audit($request, 'music.created', $track);

        return redirect()->route('admin.music-tracks.index')->with('success', 'Track added.');
    }

    public function update(Request $request, RoomMusicTrack $musicTrack): RedirectResponse
    {
        $data = $this->validated($request, false);
        if ($request->hasFile('audio')) {
            $newPath = $request->file('audio')->store('room-music', 'public');
            $oldPath = $musicTrack->file_path;
            $data['file_path'] = $newPath;
            $musicTrack->update($data);
            Storage::disk('public')->delete($oldPath);
        } else {
            $musicTrack->update($data);
        }
        $this->audit($request, 'music.updated', $musicTrack);

        return redirect()->route('admin.music-tracks.index')->with('success', 'Track updated.');
    }

    private function validated(Request $request, bool $creating): array
    {
        $data = $request->validate([
            'title_en' => ['required', 'string', 'max:160'],
            'title_ar' => ['required', 'string', 'max:160'],
            'artist' => ['nullable', 'string', 'max:160'],
            'sort_order' => ['required', 'integer', 'min:0', 'max:9999'],
            'audio' => [$creating ? 'required' : 'nullable', 'file',
                'mimetypes:audio/mpeg,audio/mp4,audio/aac,audio/ogg,audio/wav,audio/x-wav', 'max:24576'],
            'rights_confirmed' => [$creating || $request->hasFile('audio') ? 'accepted' : 'nullable'],
        ]);
        unset($data['audio'], $data['rights_confirmed']);
        $data['is_active'] = $request->boolean('is_active');

        return $data;
    }

    private function audit(Request $request, string $action, RoomMusicTrack $track): void
    {
        AdminAudit::create([
            'admin_id' => $request->user()->id, 'action' => $action,
            'target_type' => RoomMusicTrack::class, 'target_id' => $track->id,
            'ip_address' => $request->ip(), 'user_agent' => $request->userAgent(),
        ]);
    }
}
