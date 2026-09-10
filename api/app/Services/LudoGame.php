<?php

namespace App\Services;

class LudoGame
{
    // Player indexes always use these offsets, including a two-player match.
    public const OFFSETS = [0, 13, 26, 39];

    public const SAFE = [0, 8, 13, 21, 26, 34, 39, 47];

    public function initialState(int $players): array
    {
        return ['tokens' => array_fill(0, $players, [-1, -1, -1, -1]), 'turn' => 0,
            'dice' => null, 'legal' => [], 'winner' => null, 'sixes' => 0, 'last_roll' => null];
    }

    public function roll(array $state): array
    {
        abort_unless($state['winner'] === null && $state['dice'] === null, 409);

        return $this->resolveRoll($state, random_int(1, 6));
    }

    /** Separate deterministic rule resolution from the server's random source. */
    public function resolveRoll(array $state, int $dice): array
    {
        abort_unless($dice >= 1 && $dice <= 6 && $state['winner'] === null && $state['dice'] === null, 409);
        $state['last_roll'] = $dice;
        $state['sixes'] = $dice === 6 ? $state['sixes'] + 1 : 0;
        if ($state['sixes'] === 3) {
            return $this->next($state);
        }
        $state['dice'] = $dice;
        $state['legal'] = [];
        foreach ($state['tokens'][$state['turn']] as $token => $progress) {
            if (($progress === -1 && $dice === 6) || ($progress >= 0 && $progress + $dice <= 57)) {
                $state['legal'][] = $token;
            }
        }
        if ($state['legal'] === []) {
            if ($dice !== 6) {
                return $this->next($state);
            }
            $state['dice'] = null;
        }

        return $state;
    }

    public function move(array $state, int $token): array
    {
        abort_unless($state['winner'] === null && $state['dice'] !== null && in_array($token, $state['legal'], true), 409);
        $player = $state['turn'];
        $old = $state['tokens'][$player][$token];
        $progress = $old === -1 ? 0 : $old + $state['dice'];
        $state['tokens'][$player][$token] = $progress;
        $captured = false;
        if ($progress <= 50) {
            $square = ($progress + self::OFFSETS[$player]) % 52;
            if (! in_array($square, self::SAFE, true)) {
                foreach ($state['tokens'] as $opponent => $tokens) {
                    if ($opponent === $player) {
                        continue;
                    }
                    foreach ($tokens as $index => $position) {
                        if ($position >= 0 && $position <= 50 && ($position + self::OFFSETS[$opponent]) % 52 === $square) {
                            $state['tokens'][$opponent][$index] = -1;
                            $captured = true;
                        }
                    }
                }
            }
        }
        $extra = $state['dice'] === 6 || $captured || $progress === 57;
        $state['dice'] = null;
        $state['legal'] = [];
        if (count(array_filter($state['tokens'][$player], fn ($p) => $p === 57)) === 4) {
            $state['winner'] = $player;

            return $state;
        }

        return $extra ? $state : $this->next($state);
    }

    private function next(array $state): array
    {
        $state['turn'] = ($state['turn'] + 1) % count($state['tokens']);
        $state['dice'] = null;
        $state['legal'] = [];
        $state['sixes'] = 0;

        return $state;
    }
}
