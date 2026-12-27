<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\Storage;

class Room extends Model
{
    use HasFactory;

    public const SEAT_COUNTS = [4, 6, 8, 10];
    public const TYPES = ['normal', 'wedding', 'cinema', 'courtroom'];
    public const COURTROOM_ROLES = [1=>'judge', 2=>'lawyer_one', 3=>'lawyer_two', 4=>'defendant', 5=>'witness', 6=>'claimant'];

    protected $guarded = [];

    protected $hidden = ['pin_hash', 'pin_encrypted'];

    protected $attributes = [
        'language' => 'EN',
        'tag' => 'chatting',
        'room_type' => 'normal',
        'seat_count' => 10,
        'max_members' => 100,
        'is_featured' => false,
        'is_locked' => false,
    ];

    protected function casts(): array
    {
        return [
            'is_featured' => 'boolean', 'is_locked' => 'boolean',
            'closed_at' => 'datetime', 'music_playing' => 'boolean', 'courtroom_roles' => 'array',
            'music_position_ms' => 'integer', 'music_revision' => 'integer',
            'music_changed_at' => 'datetime', 'gift_gold' => 'integer',
        ];
    }

    /**
     * A room levels up with the Gold gifted inside it. Reaching level n takes
     * 500 x (n - 1)^2 Gold in total: 500, 2,000, 4,500 and so on, up to 100.
     */
    public function levelPayload(): array
    {
        $gold = (int) $this->gift_gold;
        $level = min(100, 1 + (int) floor(sqrt($gold / 500)));

        return [
            'number' => $level,
            'gold' => $gold,
            'from' => 500 * ($level - 1) ** 2,
            'next' => $level === 100 ? null : 500 * $level ** 2,
        ];
    }

    protected static function booted(): void
    {
        static::creating(function (Room $room) {
            do {
                $room->public_id = (string) random_int(100000, 999999);
            } while (static::where('public_id', $room->public_id)->exists());
        });
    }

    public function getRouteKeyName(): string { return 'public_id'; }

    public function host(): BelongsTo { return $this->belongsTo(User::class, 'host_user_id')->withTrashed(); }
    public function members(): HasMany { return $this->hasMany(RoomMember::class); }
    public function groupMembers(): HasMany { return $this->hasMany(RoomGroupMember::class); }
    public function seats(): HasMany { return $this->hasMany(RoomSeat::class)->orderBy('position'); }
    public function messages(): HasMany { return $this->hasMany(RoomMessage::class); }
    public function musicTrack(): BelongsTo { return $this->belongsTo(RoomMusicTrack::class, 'music_track_id'); }
    public function weddingGroom(): BelongsTo { return $this->belongsTo(User::class, 'wedding_groom_id'); }
    public function weddingBride(): BelongsTo { return $this->belongsTo(User::class, 'wedding_bride_id'); }
    public function boardGameSessions(): HasMany { return $this->hasMany(BoardGameSession::class); }
    public function imageUrl(): ?string { return $this->image_path ? Storage::disk('public')->url($this->image_path) : null; }
    public function backgroundUrl(): ?string { return $this->background_path ? Storage::disk('public')->url($this->background_path) : null; }
}
