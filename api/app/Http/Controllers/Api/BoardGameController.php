<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BoardGameSession;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\User;
use App\Services\ColorClashGame;
use App\Services\LudoGame;
use App\Services\PoolSimulation;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class BoardGameController extends Controller
{
    public function show(Request $request, Room $room, string $game): JsonResponse
    {
        $this->game($game);

        return DB::transaction(function () use ($request, $room, $game) {
            $room = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->member($request, $room);
            $session = BoardGameSession::where('room_id', $room->id)->where('game', $game)->latest('id')->first();

            return response()->json(['session' => $session ? $this->payload($request, $room, $session) : null]);
        });
    }

    public function store(Request $request, Room $room, string $game): JsonResponse
    {
        $this->game($game);
        $playerCount = $game === 'pool'
            ? (int) ($request->validate(['player_count' => ['sometimes', 'integer', Rule::in([2, 4])]])['player_count'] ?? 4)
            : null;

        return DB::transaction(function () use ($request, $room, $game, $playerCount) {
            // All session writers acquire ROOM then SESSION, in this order.
            $room = Room::whereKey($room->id)->lockForUpdate()->firstOrFail();
            $this->member($request, $room);
            $this->host($request, $room);
            $previous = BoardGameSession::where('room_id', $room->id)->where('game', $game)->latest('id')->lockForUpdate()->first();
            if ($previous && $previous->status !== 'finished') {
                return response()->json(['session' => $this->payload($request, $room, $previous)]);
            }
            $state = $this->initial($game, 0);
            if ($game === 'pool') {
                $state['lobby_player_count'] = $playerCount;
            }
            $session = BoardGameSession::create(['room_id' => $room->id, 'host_user_id' => $room->host_user_id,
                'game' => $game, 'players' => [], 'state' => $state]);

            return response()->json(['session' => $this->payload($request, $room, $session)], 201);
        });
    }

    public function join(Request $request, BoardGameSession $session): JsonResponse
    {
        return $this->mutate($request, $session, function ($session, $room) use ($request) {
            abort_unless($session->status === 'lobby', 409);
            $players = $session->players;
            abort_if(in_array($request->user()->id, $players, true), 409);
            $capacity = $session->game === 'pool' ? ($session->state['lobby_player_count'] ?? 4) : 4;
            abort_if(count($players) >= $capacity, 409);
            $players[] = $request->user()->id;
            $session->players = $players;
        });
    }

    public function start(Request $request, BoardGameSession $session): JsonResponse
    {
        return $this->mutate($request, $session, function ($session, $room) use ($request) {
            $this->host($request, $room);
            abort_unless($session->status === 'lobby', 409);
            $count = count($session->players);
            $required = $session->game === 'pool' ? ($session->state['lobby_player_count'] ?? 4) : null;
            abort_unless($session->game === 'pool' ? $count === $required : ($count >= 2 && $count <= 4), 422);
            $members = RoomMember::where('room_id', $room->id)->whereIn('user_id', $session->players)->lockForUpdate()->get();
            abort_unless($members->count() === $count && User::whereIn('id', $session->players)->count() === $count, 409);
            $session->state = $this->initial($session->game, $count);
            $session->status = 'active';
            $session->started_at = now();
            $session->played_user_ids = [];
            $session->reward_policy = app(\App\Services\GameRewards::class)->policy();
        });
    }

    public function action(Request $request, BoardGameSession $session): JsonResponse
    {
        return $this->mutate($request, $session, function ($session, $room) use ($request) {
            abort_unless($session->status === 'active', 409);
            $state = $session->state;
            $index = array_search($request->user()->id, $session->players, true);
            abort_unless($index !== false && $index === $state[$session->game === 'pool' ? 'player' : 'turn'], 403);
            $data = $request->validate(['action' => ['required', Rule::in(match ($session->game) {
                'pool' => ['shoot', 'place'], 'cards' => ['play', 'draw', 'pass'], default => ['roll', 'move'],
            })]]);
            if ($session->game === 'pool') {
                $pool = new PoolSimulation;
                if ($data['action'] === 'shoot') {
                    $shot = $request->validate(['angle' => 'required|numeric|between:-1000000,1000000', 'power' => 'required|numeric|between:0,1',
                        'spin_x' => 'sometimes|numeric|between:-1,1', 'spin_y' => 'sometimes|numeric|between:-1,1', 'called_pocket' => 'nullable|integer|between:0,5']);
                    $state = $pool->shoot($state, (float) $shot['angle'], (float) $shot['power'], (float) ($shot['spin_x'] ?? 0), (float) ($shot['spin_y'] ?? 0), isset($shot['called_pocket']) ? (int) $shot['called_pocket'] : null);
                    $state['last_shot_version'] = $session->version + 1;
                } else {
                    $place = $request->validate(['x' => 'required|numeric|between:13,987', 'y' => 'required|numeric|between:13,487']);
                    $state = $pool->place($state, (float) $place['x'], (float) $place['y']);
                }
            } elseif ($session->game === 'cards') {
                $cards = new ColorClashGame;
                if ($data['action'] === 'play') {
                    $move = $request->validate(['card' => 'required|integer|min:0|max:107', 'color' => ['nullable', Rule::in(ColorClashGame::COLORS)], 'declare' => 'sometimes|boolean']);
                    $state = $cards->play($state, (int) $move['card'], $move['color'] ?? null, (bool) ($move['declare'] ?? false));
                } else {
                    $state = $data['action'] === 'draw' ? $cards->draw($state) : $cards->pass($state);
                }
            } else {
                $ludo = new LudoGame;
                if ($data['action'] === 'roll') {
                    $state = $ludo->roll($state);
                } else {
                    $move = $request->validate(['token' => 'required|integer|between:0,3']);
                    $state = $ludo->move($state, (int) $move['token']);
                }
            }
            $session->state = $state;
            $session->played_user_ids = array_values(array_unique([...($session->played_user_ids ?? []), $request->user()->id]));
            if ($state['winner'] !== null) {
                $session->status = 'finished';
            }
        });
    }

    public function finish(Request $request, BoardGameSession $session): JsonResponse
    {
        return $this->mutate($request, $session, function ($session, $room) use ($request) {
            $this->host($request, $room);
            abort_if($session->status === 'finished', 409);
            $session->status = 'finished';
        });
    }

    private function mutate(Request $request, BoardGameSession $session, callable $change): JsonResponse
    {
        return DB::transaction(function () use ($request, $session, $change) {
            $room = Room::whereKey($session->room_id)->lockForUpdate()->firstOrFail();
            $this->member($request, $room);
            $session = BoardGameSession::whereKey($session->id)->lockForUpdate()->firstOrFail();
            $data = $request->validate(['version' => 'required|integer|min:0']);
            abort_unless((int) $data['version'] === $session->version, 409);
            $change($session, $room);
            app(\App\Services\GameRewards::class)->settle($session);
            $session->version++;
            $session->save();

            return response()->json(['session' => $this->payload($request, $room, $session)]);
        });
    }

    private function payload(Request $request, Room $room, BoardGameSession $session): array
    {
        $users = User::withTrashed()->whereIn('id', $session->players)->get()->keyBy('id');
        $index = array_search($request->user()->id, $session->players, true);

        return ['id' => $session->public_id, 'status' => $session->status, 'version' => $session->version,
            'reward' => $session->reward_result[(string)$request->user()->id] ?? null,
            'reward_policy' => $session->reward_policy,
            'players' => array_map(fn ($id) => ['id' => (string) $users[$id]->public_id, 'name' => $users[$id]->name, 'avatar_url' => $users[$id]->avatarUrl()], $session->players),
            'state' => $session->game === 'cards' ? (new ColorClashGame)->visible($session->state, $index === false ? null : $index) : $session->state, 'is_host' => \App\Services\RoomPermissions::manageGames($room, $request->user()),
            'is_player' => $index !== false, 'my_index' => $index === false ? null : $index];
    }

    private function member(Request $request, Room $room): void
    {
        abort_if($room->closed_at !== null, 409);
        abort_unless(RoomMember::where('room_id', $room->id)->where('user_id', $request->user()->id)->lockForUpdate()->first(), 403);
    }

    private function host(Request $request, Room $room): void
    {
        abort_unless(\App\Services\RoomPermissions::manageGames($room, $request->user()), 403);
    }

    private function game(string $game): void
    {
        abort_unless(in_array($game, ['pool', 'ludo', 'cards'], true), 404);
    }

    private function initial(string $game, int $players): array
    {
        return match ($game) {
            'pool' => (new PoolSimulation)->initialState($players === 4 ? 4 : 2),
            'cards' => (new ColorClashGame)->initialState($players),
            default => (new LudoGame)->initialState($players),
        };
    }
}
