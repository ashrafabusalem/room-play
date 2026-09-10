<?php

namespace Tests\Feature;

use App\Services\ColorClashGame;
use Tests\TestCase;

class ColorClashGameTest extends TestCase
{
    public function test_simulated_matches_conserve_every_card_and_keep_turns_valid(): void
    {
        $g = new ColorClashGame;
        foreach ([2, 3, 4] as $players) {
            $s = $g->initialState($players);
            for ($move = 0; $move < 250 && $s['winner'] === null; $move++) {
                $legal = array_values(array_filter($s['hands'][$s['turn']], fn ($card) => $g->canPlay($s, $card)));
                if ($legal !== []) {
                    $s = $g->play($s, $legal[0]['id'], 'red', true);
                } else {
                    $s = $s['drawn'] === null ? $g->draw($s) : $g->pass($s);
                }
                $cards = array_merge($s['deck'], $s['discard'], ...$s['hands']);
                $this->assertCount(108, $cards);
                $this->assertCount(108, array_unique(array_column($cards, 'id')));
                $this->assertGreaterThanOrEqual(0, $s['turn']);
                $this->assertLessThan($players, $s['turn']);
            }
        }
    }

    private function card(int $id, string $color = 'red', string $value = '3'): array
    {
        return compact('id', 'color', 'value');
    }

    private function state(array $hand): array
    {
        return ['hands' => [$hand, [$this->card(20, 'blue', '8')]],
            'deck' => [$this->card(30, 'green', '7'), $this->card(31, 'blue', '4'), $this->card(32, 'yellow', '1'), $this->card(33, 'yellow', '2')],
            'discard' => [$this->card(50)], 'color' => 'red', 'turn' => 0, 'direction' => 1, 'drawn' => null, 'winner' => null];
    }

    public function test_deck_is_complete_unique_and_deals_seven(): void
    {
        $s = (new ColorClashGame)->initialState(4);
        $cards = array_merge($s['deck'], $s['discard'], ...$s['hands']);
        $this->assertCount(108, $cards);
        $this->assertCount(108, array_unique(array_column($cards, 'id')));
        $this->assertSame([7, 7, 7, 7], array_map('count', $s['hands']));
        $this->assertTrue(ctype_digit($s['discard'][0]['value']));
    }

    public function test_matching_and_draw_four_restriction(): void
    {
        $g = new ColorClashGame;
        $s = $this->state([$this->card(1), $this->card(2, 'wild', 'draw4')]);
        $this->assertTrue($g->canPlay($s, $this->card(3, 'blue', '3')));
        $this->assertFalse($g->canPlay($s, $this->card(4, 'blue', '5')));
        $this->assertFalse($g->canPlay($s, $s['hands'][0][1]));
        $s['hands'][0] = [$this->card(2, 'wild', 'draw4')];
        $this->assertTrue($g->canPlay($s, $s['hands'][0][0]));
    }

    public function test_declaration_penalty_and_win(): void
    {
        $g = new ColorClashGame;
        $s = $this->state([$this->card(1), $this->card(2)]);
        $this->assertCount(3, $g->play($s, 1, null, false)['hands'][0]);
        $this->assertCount(1, $g->play($s, 1, null, true)['hands'][0]);
        $s['hands'][0] = [$this->card(1)];
        $this->assertSame(0, $g->play($s, 1, null, false)['winner']);
    }

    public function test_reverse_skip_and_draw_penalties(): void
    {
        $g = new ColorClashGame;
        foreach (['reverse', 'skip', 'draw2', 'draw4'] as $v) {
            $s = $this->state([$this->card(1, $v === 'draw4' ? 'wild' : 'red', $v), $this->card(2, 'blue', '9')]);
            $next = $g->play($s, 1, 'green', true);
            $this->assertSame(0, $next['turn']);
            if ($v === 'draw2') {
                $this->assertCount(3, $next['hands'][1]);
            }
            if ($v === 'draw4') {
                $this->assertCount(5, $next['hands'][1]);
            }
        }
    }

    public function test_draw_unplayable_passes_and_playable_allows_only_new_card(): void
    {
        $g = new ColorClashGame;
        $s = $this->state([$this->card(1)]);
        $this->assertSame(1, $g->draw($s)['turn']);
        $s['deck'][] = $this->card(60);
        $draw = $g->draw($s);
        $this->assertSame(60, $draw['drawn']);
        $this->assertFalse($g->canPlay($draw, $this->card(1)));
        $this->assertSame(1, $g->pass($draw)['turn']);
    }

    public function test_recycling_keeps_top_discard_and_preserves_cards(): void
    {
        $g = new ColorClashGame;
        $s = $this->state([$this->card(1)]);
        $s['deck'] = [];
        $s['discard'] = [$this->card(70, 'blue', '2'), $this->card(50)];
        $next = $g->draw($s);
        $this->assertSame(50, $next['discard'][0]['id']);
        $this->assertSame(70, $next['hands'][0][1]['id']);
    }
}
