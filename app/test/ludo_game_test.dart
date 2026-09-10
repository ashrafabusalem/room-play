import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/games/ludo_game.dart';
import 'package:room_play/features/games/ludo_painter.dart';

LudoGame state(List<List<int>> tokens, {int turn = 0, int sixes = 0}) =>
    LudoGame.fromJson({
      'tokens': tokens,
      'turn': turn,
      'dice': null,
      'legal': <int>[],
      'winner': null,
      'sixes': sixes,
    });

void main() {
  test('requires two to four players', () {
    expect(() => LudoGame(players: 1), throwsArgumentError);
    expect(() => LudoGame(players: 5), throwsArgumentError);
    for (final n in [2, 3, 4]) {
      expect(LudoGame(players: n).players, n);
    }
  });
  test('yard requires six; entering the track earns another roll', () {
    final game = LudoGame(players: 2);
    expect(game.roll(5).turn, 1);
    final six = game.roll(6);
    expect(six.legal, [0, 1, 2, 3]);
    final moved = six.move(0);
    expect(moved.tokens[0], [0, -1, -1, -1]);
    expect(moved.turn, 0);
    expect(moved.dice, isNull);
    expect(game.tokens[0], [-1, -1, -1, -1]);
  });
  test('third consecutive six forfeits without a move', () {
    final game = LudoGame(players: 2).roll(6).move(0).roll(6).move(0);
    final third = game.roll(6);
    expect(third.turn, 1);
    expect(third.sixes, 0);
    expect(third.dice, isNull);
    expect(third.tokens, game.tokens);
  });
  test('capture uses global offsets and awards extra turn', () {
    final game = state([
      [12, -1, -1, -1],
      [0, 1, -1, -1],
    ]).roll(2).move(0);
    expect(game.tokens[1], [0, -1, -1, -1]);
    expect(game.turn, 0);
  });
  test('every safe square protects opposing tokens', () {
    for (final square in LudoGame.safeSquares) {
      final attacker = (square + 51) % 52;
      // Square zero is reached by leaving the yard, not wrapping the lane.
      final game = state([
        [square == 0 ? -1 : attacker, -1, -1, -1],
        [(square - 13 + 52) % 52, -1, -1, -1],
      ]).roll(square == 0 ? 6 : 1).move(0);
      expect(game.tokens[1][0], (square - 13 + 52) % 52);
    }
  });
  test('home lane cannot capture track tokens and requires exact finish', () {
    final lane = state([
      [50, -1, -1, -1],
      [38, -1, -1, -1],
    ]).roll(1).move(0);
    expect(lane.tokens[0][0], 51);
    expect(lane.tokens[1][0], 38);
    final near = state([
      [56, 57, 57, 57],
      [-1, -1, -1, -1],
    ]);
    expect(near.roll(2).turn, 1);
    final won = near.roll(1).move(0);
    expect(won.winner, 0);
    expect(() => won.roll(6), throwsStateError);
  });
  test('finishing a token grants extra turn', () {
    final game = state([
      [55, -1, -1, -1],
      [-1, -1, -1, -1],
    ]).roll(2).move(0);
    expect(game.turn, 0);
    expect(game.winner, isNull);
    expect(game.tokens[0][0], 57);
  });
  test('no legal move passes, except six retains the turn', () {
    final game = state([
      [56, 57, 57, 57],
      [-1, -1, -1, -1],
    ]);
    expect(game.roll(5).turn, 1);
    expect(game.roll(6).turn, 0);
    expect(game.roll(6).sixes, 1);
  });
  test('cannot roll twice or move a token outside legal list', () {
    expect(() => LudoGame().move(0), throwsStateError);
    final rolled = LudoGame().roll(6);
    expect(() => rolled.roll(1), throwsStateError);
    expect(() => rolled.move(4), throwsStateError);
    expect(() => LudoGame().roll(0), throwsArgumentError);
    expect(() => rolled.tokens[0][0] = 4, throwsUnsupportedError);
    expect(LudoGame.fromJson(rolled.toJson()).toJson(), rolled.toJson());
  });
  test('route has 52 unique cells; home entry skips the last route cell', () {
    expect(LudoPainter.route.length, 52);
    expect(LudoPainter.route.toSet().length, 52);
    for (var p = 0; p < 4; p++) {
      expect(
        LudoPainter.position(p, 0, 50),
        LudoPainter.route[(p * 13 + 50) % 52],
      );
      expect(
        LudoPainter.position(p, 0, 51),
        isNot(LudoPainter.route[(p * 13 + 51) % 52]),
      );
      final before = LudoPainter.position(p, 0, 50);
      final after = LudoPainter.position(p, 0, 51);
      expect((after - before).distance, 1);
    }
  });
}
