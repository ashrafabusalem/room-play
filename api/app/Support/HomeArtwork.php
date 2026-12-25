<?php

namespace App\Support;

final class HomeArtwork
{
    public const LABELS = [
        'banner-games' => 'Games banner / بانر الألعاب',
        'banner-rooms' => 'Voice rooms banner / بانر الغرف الصوتية',
        'pool' => '8 Ball / بلياردو 8',
        'ludo' => 'Ludo / لودو',
        'spy' => 'Spy / الجاسوس',
        'truth' => 'Truth or Dare / الصراحة أو الجرأة',
    ];

    public static function path(string $key): string
    {
        if (!array_key_exists($key, self::LABELS)) {
            throw new \InvalidArgumentException('Unknown artwork');
        }
        return 'images/home-v34/'.$key.'.png';
    }
}
