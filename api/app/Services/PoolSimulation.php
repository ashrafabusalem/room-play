<?php

namespace App\Services;

/** Authoritative port of PoolTable/PoolRules; fixed 240 Hz, at most 30 seconds. */
class PoolSimulation
{
    private const POCKETS = [[0, 0], [500, 0], [1000, 0], [0, 500], [500, 500], [1000, 500]];

    public function initialState(int $playerCount = 2): array
    {
        abort_unless(in_array($playerCount, [2, 4], true), 422);
        $balls = [['number' => 0, 'x' => 240.0, 'y' => 250.0, 'pocketed' => false]];
        $numbers = [1, 9, 2, 3, 8, 10, 11, 4, 12, 5, 6, 13, 7, 14, 15];
        $i = 0;
        for ($row = 0; $row < 5; $row++) {
            for ($col = 0; $col <= $row; $col++) {
                $balls[] = ['number' => $numbers[$i++], 'x' => 700 + $row * 22.6,
                    'y' => 250 + ($col - $row / 2) * 26.1, 'pocketed' => false];
            }
        }

        return ['balls' => $balls, 'player' => 0, 'player_count' => $playerCount, 'player_one_group' => null,
            'break_shot' => true, 'ball_in_hand' => false, 'foul' => null, 'winner' => null];
    }

    public function place(array $state, float $x, float $y): array
    {
        abort_unless($state['ball_in_hand'] && $state['winner'] === null, 409);
        abort_unless(is_finite($x) && is_finite($y) && $x >= 13 && $x <= 987 && $y >= 13 && $y <= 487, 422);
        foreach (self::POCKETS as [$px, $py]) {
            abort_if(hypot($x - $px, $y - $py) < 38, 422);
        }
        foreach ($state['balls'] as $ball) {
            abort_if($ball['number'] !== 0 && ! $ball['pocketed'] && hypot($x - $ball['x'], $y - $ball['y']) < 27, 422);
        }
        $state['balls'][0] = ['number' => 0, 'x' => $x, 'y' => $y, 'pocketed' => false];
        $state['ball_in_hand'] = false;

        return $state;
    }

    public function shoot(array $state, float $angle, float $power, float $spinX = 0, float $spinY = 0, ?int $calledPocket = null): array
    {
        abort_unless(! $state['ball_in_hand'] && $state['winner'] === null, 409);
        foreach ([$angle, $power, $spinX, $spinY] as $value) {
            abort_unless(is_finite($value), 422);
        }
        abort_unless($power >= 0 && $power <= 1 && ($calledPocket === null || ($calledPocket >= 0 && $calledPocket <= 5)), 422);
        $snapshot = array_intersect_key($state, array_flip(['balls', 'player', 'player_count', 'player_one_group', 'break_shot', 'ball_in_hand', 'foul', 'winner']));
        $balls = $state['balls'];
        $before = array_column(array_filter($balls, fn ($b) => ! $b['pocketed'] && $b['number'] !== 0), 'number');
        foreach ($balls as &$ball) {
            $ball['vx'] = 0.0;
            $ball['vy'] = 0.0;
        }
        unset($ball);
        $inputSpinX = $spinX;
        $inputSpinY = $spinY;
        $length = hypot($spinX, $spinY);
        if ($length > 1) {
            $spinX /= $length;
            $spinY /= $length;
        }
        $dx = cos($angle);
        $dy = sin($angle);
        $balls[0]['vx'] = $dx * (90 + $power * 1310);
        $balls[0]['vy'] = $dy * (90 + $power * 1310);
        $pots = [];
        $rails = [];
        $firstHit = null;
        $eightPocket = null;
        $railAfter = false;
        $dt = 1 / 240;
        for ($tick = 0; $tick < 7200; $tick++) {
            foreach ($balls as &$b) {
                if ($b['pocketed']) {
                    continue;
                }
                $b['x'] += $b['vx'] * $dt;
                $b['y'] += $b['vy'] * $dt;
                $speed = hypot($b['vx'], $b['vy']);
                $factor = $speed < 75 * $dt ? 0 : ($speed - 75 * $dt) / $speed;
                $b['vx'] *= $factor;
                $b['vy'] *= $factor;
                foreach (self::POCKETS as $index => [$px, $py]) {
                    if (hypot($px - $b['x'], $py - $b['y']) < 29) {
                        $b['pocketed'] = true;
                        $b['vx'] = $b['vy'] = 0;
                        $pots[] = $b['number'];
                        if ($b['number'] === 8) {
                            $eightPocket = $index;
                        }

                        continue 2;
                    }
                }
                $topGap = $b['x'] < 32 || $b['x'] > 968 || abs($b['x'] - 500) < 26;
                $sideGap = $b['y'] < 32 || $b['y'] > 468;
                $bounced = false;
                if ($b['x'] < 13 && (! $sideGap || $b['x'] < -12)) {
                    $b['x'] = 13;
                    $b['vx'] = abs($b['vx']) * .86;
                    $bounced = true;
                }
                if ($b['x'] > 987 && (! $sideGap || $b['x'] > 1012)) {
                    $b['x'] = 987;
                    $b['vx'] = -abs($b['vx']) * .86;
                    $bounced = true;
                }
                if ($b['y'] < 13 && (! $topGap || $b['y'] < -12)) {
                    $b['y'] = 13;
                    $b['vy'] = abs($b['vy']) * .86;
                    $bounced = true;
                }
                if ($b['y'] > 487 && (! $topGap || $b['y'] > 512)) {
                    $b['y'] = 487;
                    $b['vy'] = -abs($b['vy']) * .86;
                    $bounced = true;
                }
                if ($bounced) {
                    $rails[$b['number']] = true;
                    if ($firstHit !== null) {
                        $railAfter = true;
                    }
                    if ($b['number'] === 0) {
                        $vx = $b['vx'];
                        $b['vx'] += -$b['vy'] * $spinX * .12;
                        $b['vy'] += $vx * $spinX * .12;
                        $spinX *= .5;
                        $spinY *= .5;
                    }
                }
            }
            unset($b);
            for ($i = 0; $i < count($balls); $i++) {
                if ($balls[$i]['pocketed']) {
                    continue;
                }
                for ($j = $i + 1; $j < count($balls); $j++) {
                    if ($balls[$j]['pocketed']) {
                        continue;
                    }
                    $a = &$balls[$i];
                    $b = &$balls[$j];
                    $x = $b['x'] - $a['x'];
                    $y = $b['y'] - $a['y'];
                    $distance = hypot($x, $y);
                    if ($distance >= 26) {
                        unset($a, $b);

                        continue;
                    }
                    $nx = $distance < .00001 ? 1 : $x / $distance;
                    $ny = $distance < .00001 ? 0 : $y / $distance;
                    $correction = (26 - $distance) / 2 + .0001;
                    $a['x'] -= $nx * $correction;
                    $a['y'] -= $ny * $correction;
                    $b['x'] += $nx * $correction;
                    $b['y'] += $ny * $correction;
                    $impulse = ($a['vx'] - $b['vx']) * $nx + ($a['vy'] - $b['vy']) * $ny;
                    if ($impulse > 0) {
                        $a['vx'] -= $nx * $impulse * .985;
                        $a['vy'] -= $ny * $impulse * .985;
                        $b['vx'] += $nx * $impulse * .985;
                        $b['vy'] += $ny * $impulse * .985;
                        if ($a['number'] === 0 && $firstHit === null) {
                            $firstHit = $b['number'];
                            $a['vx'] += $dx * (-$spinY * $impulse * .32) - $ny * $spinX * $impulse * .10;
                            $a['vy'] += $dy * (-$spinY * $impulse * .32) + $nx * $spinX * $impulse * .10;
                            $spinX *= .35;
                            $spinY *= .35;
                        }
                    }
                    unset($a, $b);
                }
            }
            $spinX *= exp(-$dt * .45);
            $spinY *= exp(-$dt * .45);
            if (! array_filter($balls, fn ($b) => ! $b['pocketed'] && hypot($b['vx'], $b['vy']) > .01)) {
                break;
            }
        }
        $state = $this->resolve($state, $before, $pots, $firstHit, $railAfter, count(array_diff(array_keys($rails), [0])), $eightPocket, $calledPocket);
        if ($snapshot['break_shot'] && in_array(8, $pots, true)) {
            for ($x = 700; $x >= 40; $x -= 27) {
                if (! array_filter($balls, fn ($b) => ! $b['pocketed'] && hypot($b['x'] - $x, $b['y'] - 250) <= 27)) {
                    foreach ($balls as &$b) {
                        if ($b['number'] === 8) {
                            $b['x'] = $x;
                            $b['y'] = 250;
                            $b['pocketed'] = false;
                        }
                    }
                    unset($b);
                    break;
                }
            }
        }
        foreach ($balls as &$b) {
            unset($b['vx'], $b['vy']);
        }
        unset($b);
        $state['balls'] = $balls;
        $state['last_shot'] = ['before' => $snapshot, 'angle' => $angle, 'power' => $power,
            'spin_x' => $inputSpinX, 'spin_y' => $inputSpinY, 'called_pocket' => $calledPocket];

        return $state;
    }

    public function resolve(array $state, array $before, array $pots, ?int $firstHit, bool $railAfter, int $breakRails, ?int $eightPocket, ?int $calledPocket): array
    {
        $shooter = $state['player'];
        $playerCount = $state['player_count'] ?? 2;
        $team = $shooter % 2;
        $wasBreak = $state['break_shot'];
        $group = $state['player_one_group'];
        if ($team === 1 && $group !== null) {
            $group = $group === 'solids' ? 'stripes' : 'solids';
        }
        $owns = fn ($n) => $n !== 0 && $n !== 8 && ($n < 8 ? 'solids' : 'stripes') === $group;
        $hasOwn = count(array_filter($before, $owns)) > 0;
        $legal = $firstHit !== null && $firstHit !== 0 && ($wasBreak || ($group === null ? $firstHit !== 8 : ($hasOwn ? $owns($firstHit) : $firstHit === 8)));
        $state['foul'] = in_array(0, $pots, true) ? 'scratch' : ($firstHit === null ? 'noContact' : (! $legal ? 'wrongBall' :
            ($wasBreak && count(array_diff($pots, [0])) === 0 && $breakRails < 4 ? 'illegalBreak' :
            (! $wasBreak && $pots === [] && ! $railAfter ? 'noRail' : null))));
        if (in_array(8, $pots, true) && ! $wasBreak) {
            $state['winner'] = $group !== null && ! $hasOwn && $state['foul'] === null && $calledPocket !== null && $calledPocket === $eightPocket ? $team : 1 - $team;

            return $state;
        }
        if (! $wasBreak && $state['foul'] === null && $group === null) {
            foreach ($pots as $number) {
                if ($number === 0 || $number === 8) {
                    continue;
                }
                $group = $number < 8 ? 'solids' : 'stripes';
                $state['player_one_group'] = $team === 0 ? $group : ($group === 'solids' ? 'stripes' : 'solids');
                break;
            }
        }
        $continues = false;
        foreach ($pots as $number) {
            if ($number !== 0 && $number !== 8 && ($wasBreak || ($number < 8 ? 'solids' : 'stripes') === $group)) {
                $continues = true;
            }
        }
        if ($playerCount === 4) {
            $state['player'] = ($shooter + ($state['foul'] === null && $continues ? 2 : 1)) % 4;
        } elseif ($state['foul'] !== null || ! $continues) {
            $state['player'] = 1 - $shooter;
        }
        $state['break_shot'] = false;
        $state['ball_in_hand'] = $state['foul'] !== null;

        return $state;
    }
}
