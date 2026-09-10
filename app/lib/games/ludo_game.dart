import 'dart:math';

/// Shared wire coordinates: -1 yard, 0..50 track, 51..56 lane, 57 home.
/// The 52nd route cell is drawn but skipped when entering one's home lane.
class LudoGame {
  LudoGame({int players = 4})
    : this._(
        List.generate(_playerCount(players), (_) => List.filled(4, -1)),
        0,
        null,
        const [],
        null,
        0,
      );

  LudoGame._(
    List<List<int>> tokens,
    this.turn,
    this.dice,
    List<int> legal,
    this.winner,
    this.sixes,
  ) : tokens = List.unmodifiable(
        tokens.map((row) => List<int>.unmodifiable(row)),
      ),
      legal = List.unmodifiable(legal);

  static const offsets = [0, 13, 26, 39];
  static const safeSquares = {0, 8, 13, 21, 26, 34, 39, 47};
  final List<List<int>> tokens;
  final int turn;
  final int? dice;
  final List<int> legal;
  final int? winner;
  final int sixes;
  int get players => tokens.length;

  static int _playerCount(int value) {
    if (value < 2 || value > 4) throw ArgumentError.value(value, 'players');
    return value;
  }

  factory LudoGame.fromJson(Map<String, dynamic> json) {
    final tokens = (json['tokens'] as List)
        .map((row) => (row as List).cast<int>().toList())
        .toList();
    _playerCount(tokens.length);
    final turn = json['turn'] as int;
    final dice = json['dice'] as int?;
    final winner = json['winner'] as int?;
    final sixes = json['sixes'] as int;
    final legal = (json['legal'] as List).cast<int>();
    if (tokens.any(
          (row) => row.length != 4 || row.any((p) => p < -1 || p > 57),
        ) ||
        turn < 0 ||
        turn >= tokens.length ||
        (dice != null && (dice < 1 || dice > 6)) ||
        (winner != null && (winner < 0 || winner >= tokens.length)) ||
        sixes < 0 ||
        sixes > 2 ||
        legal.any((t) => t < 0 || t > 3)) {
      throw const FormatException('Invalid Ludo state');
    }
    return LudoGame._(tokens, turn, dice, legal, winner, sixes);
  }

  Map<String, dynamic> toJson() => {
    'tokens': tokens,
    'turn': turn,
    'dice': dice,
    'legal': legal,
    'winner': winner,
    'sixes': sixes,
  };

  static int globalSquare(int player, int progress) =>
      (offsets[player] + progress) % 52;

  LudoGame roll([int? value]) {
    if (winner != null || dice != null) throw StateError('Cannot roll now');
    final rolled = value ?? Random().nextInt(6) + 1;
    if (rolled < 1 || rolled > 6) throw ArgumentError.value(rolled, 'value');
    final consecutive = rolled == 6 ? sixes + 1 : 0;
    if (consecutive == 3) {
      return LudoGame._(tokens, (turn + 1) % players, null, [], null, 0);
    }
    final moves = <int>[
      for (var i = 0; i < 4; i++)
        if (tokens[turn][i] == -1
            ? rolled == 6
            : tokens[turn][i] < 57 && tokens[turn][i] + rolled <= 57)
          i,
    ];
    if (moves.isEmpty) {
      return LudoGame._(
        tokens,
        rolled == 6 ? turn : (turn + 1) % players,
        null,
        [],
        null,
        consecutive,
      );
    }
    return LudoGame._(tokens, turn, rolled, moves, null, consecutive);
  }

  LudoGame move(int token) {
    if (winner != null || dice == null || !legal.contains(token)) {
      throw StateError('Illegal move');
    }
    final next = tokens.map((row) => row.toList()).toList();
    final destination = next[turn][token] == -1 ? 0 : next[turn][token] + dice!;
    next[turn][token] = destination;
    var captured = false;
    if (destination <= 50) {
      final square = globalSquare(turn, destination);
      if (!safeSquares.contains(square)) {
        for (var p = 0; p < players; p++) {
          if (p == turn) continue;
          for (var t = 0; t < 4; t++) {
            if (next[p][t] >= 0 &&
                next[p][t] <= 50 &&
                globalSquare(p, next[p][t]) == square) {
              next[p][t] = -1;
              captured = true;
            }
          }
        }
      }
    }
    final won = next[turn].every((p) => p == 57);
    final extra = dice == 6 || captured || destination == 57;
    return LudoGame._(
      next,
      extra || won ? turn : (turn + 1) % players,
      null,
      [],
      won ? turn : null,
      extra ? sixes : 0,
    );
  }
}
