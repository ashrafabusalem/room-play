<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Moment extends Model
{
    use SoftDeletes;
    protected $guarded = [];
    protected function casts(): array { return ['image_paths' => 'array']; }
    public function author() { return $this->belongsTo(User::class, 'user_id'); }
    public function comments() { return $this->hasMany(MomentComment::class); }
    public function likes() { return $this->belongsToMany(User::class, 'moment_likes'); }
    public function reports() { return $this->hasMany(MomentReport::class); }
}
