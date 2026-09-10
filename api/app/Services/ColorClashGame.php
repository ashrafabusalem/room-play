<?php

namespace App\Services;

/** Original colour-matching house rules. Private hands/deck never leave server. */
class ColorClashGame
{
    public const COLORS = ['red', 'green', 'yellow', 'blue'];

    public function initialState(int $players): array
    {
        $deck = [];
        foreach (self::COLORS as $color) {
            foreach (['0', ...array_merge(...array_fill(0, 2, ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'skip', 'reverse', 'draw2']))] as $value) {
                $deck[] = ['id' => count($deck), 'color' => $color, 'value' => $value];
            }
        }
        foreach (['wild', 'draw4'] as $value) {
            for ($i = 0; $i < 4; $i++) {
                $deck[] = ['id' => count($deck), 'color' => 'wild', 'value' => $value];
            }
        }
        $deck = $this->shuffle($deck);
        $hands = [];
        for ($i = 0; $i < $players; $i++) {
            $hands[] = array_splice($deck, 0, 7);
        }
        // Numeric opening card: no surprise opening penalties.
        $start = array_key_first(array_filter($deck, fn ($c) => ctype_digit($c['value'])));
        $top = array_splice($deck, $start, 1)[0];

        return ['hands' => $hands, 'deck' => $deck, 'discard' => [$top], 'color' => $top['color'],
            'turn' => 0, 'direction' => 1, 'drawn' => null, 'winner' => null];
    }

    public function canPlay(array $s, array $card): bool
    {
        if ($s['drawn'] !== null && $s['drawn'] !== $card['id']) {
            return false;
        }
        if ($card['value'] === 'draw4') {
            foreach ($s['hands'][$s['turn']] as $held) {
                if ($held['color'] === $s['color']) {
                    return false;
                }
            }

            return true;
        }

        return $card['color'] === 'wild' || $card['color'] === $s['color'] ||
            $card['value'] === end($s['discard'])['value'];
    }

    public function play(array $s, int $cardId, ?string $color, bool $declare): array
    {
        abort_unless($s['winner'] === null, 409);
        $p = $s['turn'];
        $index = array_key_first(array_filter($s['hands'][$p], fn ($c) => $c['id'] === $cardId));
        abort_unless($index !== null && $this->canPlay($s, $s['hands'][$p][$index]), 409);
        $card = $s['hands'][$p][$index];
        if ($card['color'] === 'wild') {
            abort_unless(in_array($color, self::COLORS, true), 422);
        }
        array_splice($s['hands'][$p], $index, 1);
        $s['discard'][] = $card;
        $s['color'] = $card['color'] === 'wild' ? $color : $card['color'];
        $s['drawn'] = null;
        if (count($s['hands'][$p]) === 1 && ! $declare) {
            $this->drawCards($s, $p, 2);
        }
        if ($s['hands'][$p] === []) {
            $s['winner'] = $p;
        }
        $steps = 1;
        if ($card['value'] === 'reverse') {
            $s['direction'] *= -1;
            if (count($s['hands']) === 2) {
                $steps = 2;
            }
        }
        if ($card['value'] === 'skip') {
            $steps = 2;
        }
        if (in_array($card['value'], ['draw2', 'draw4'], true)) {
            $this->drawCards($s, $this->next($s), $card['value'] === 'draw2' ? 2 : 4);
            $steps = 2;
        }
        $s['turn'] = $this->next($s, $steps);

        return $s;
    }

    public function draw(array $s): array
    {
        abort_unless($s['winner'] === null && $s['drawn'] === null, 409);
        $p = $s['turn'];
        $id = $this->drawCards($s, $p, 1);
        if ($id !== null) {
            $s['drawn'] = $id;
            if ($this->canPlay($s, end($s['hands'][$p]))) {
                return $s;
            }
        }
        $s['drawn'] = null;
        $s['turn'] = $this->next($s);

        return $s;
    }

    public function pass(array $s): array
    {
        abort_unless($s['winner'] === null && $s['drawn'] !== null, 409);
        $s['drawn'] = null;
        $s['turn'] = $this->next($s);

        return $s;
    }

    public function visible(array $s, ?int $viewer): array
    {
        $hand = $viewer === null ? [] : ($s['hands'][$viewer] ?? []);

        return ['hand' => $hand, 'counts' => array_map('count', $s['hands']),
            'top' => end($s['discard']), 'color' => $s['color'], 'turn' => $s['turn'],
            'direction' => $s['direction'], 'winner' => $s['winner'],
            'drawn' => $viewer === $s['turn'] ? $s['drawn'] : null,
            'legal' => $viewer === $s['turn'] && $s['winner'] === null
                ? array_values(array_map(fn ($c) => $c['id'], array_filter($hand, fn ($c) => $this->canPlay($s, $c)))) : []];
    }

    private function next(array $s, int $steps = 1): int
    {
        $n = count($s['hands']);

        return ($s['turn'] + $s['direction'] * $steps + $n * 2) % $n;
    }

    private function drawCards(array &$s, int $player, int $count): ?int
    {
        $id = null;
        for ($i = 0; $i < $count; $i++) {
            if ($s['deck'] === [] && count($s['discard']) > 1) {
                $top = array_pop($s['discard']);
                $s['deck'] = $this->shuffle($s['discard']);
                $s['discard'] = [$top];
            }
            if ($s['deck'] === []) {
                break;
            }
            $card = array_pop($s['deck']);
            $s['hands'][$player][] = $card;
            $id = $card['id'];
        }

        return $id;
    }

    private function shuffle(array $cards): array
    {
        for ($i = count($cards) - 1; $i > 0; $i--) {
            $j = random_int(0, $i);
            [$cards[$i],$cards[$j]] = [$cards[$j], $cards[$i]];
        }

        return $cards;
    }
}
