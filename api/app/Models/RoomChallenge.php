<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class RoomChallenge extends Model {
    protected $guarded = [];
    protected function casts(): array { return ['team_a'=>'array','team_b'=>'array','ends_at'=>'datetime','stopped_at'=>'datetime','score_a'=>'integer','score_b'=>'integer']; }
}
