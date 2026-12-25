<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class RoomMusicUpload extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected $hidden = ['source_path'];

    public function track()
    {
        return $this->belongsTo(RoomMusicTrack::class);
    }

    public function payload(): array
    {
        return ['id' => $this->id, 'title' => $this->title, 'status' => $this->status, 'error_code' => $this->error_code,
            'track' => $this->track?->is_active ? $this->track->payload() : null];
    }
}
