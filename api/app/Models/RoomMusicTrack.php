<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Storage;

class RoomMusicTrack extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return ['is_active' => 'boolean', 'sort_order' => 'integer'];
    }

    public function room()
    {
        return $this->belongsTo(Room::class);
    }

    public function payload(): array
    {
        return [
            'id' => $this->id,
            'title_en' => $this->title_en,
            'title_ar' => $this->title_ar,
            'artist' => $this->artist,
            'url' => Storage::disk('public')->url($this->file_path),
        ];
    }
}
