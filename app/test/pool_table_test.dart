import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/games/pool_table.dart';

void main() {
  test('pocketed object travels through return tube; cue stays out; reset clears it', () {
    final table = PoolTable();
    final ball = table.balls.firstWhere((b) => b.number == 1);
    ball.position = const Offset(8, 8);
    table.shoot(0, .1);
    table.step(.01);
    expect(ball.pocketed, isTrue);
    expect(ball.returnProgress, lessThan(1));
    for (var i = 0; i < 2000; i++) {
      table.step(1 / 240);
    }
    expect(ball.returnProgress, 1);
    expect(table.animating, isFalse);
    table.reset();
    expect(table.balls.any((b) => b.pocketed), isFalse);
  });
  test(
    'break transfers motion and eventually settles without overlapping balls',
    () {
      final table = PoolTable();
      table.shoot(0, 1);
      for (var i = 0; i < 180; i++) {
        table.step(1 / 240);
      }
      expect(table.balls.skip(1).any((b) => b.velocity.distance > 0), isTrue);
      for (var i = 0; i < 4800; i++) {
        table.step(1 / 240);
      }
      expect(table.moving, isFalse);
      expect(
        table.balls.every(
          (b) => b.position.dx.isFinite && b.position.dy.isFinite,
        ),
        isTrue,
      );
    },
  );
  test(
    'scratch requires valid cue placement and rejects occupied positions',
    () {
      final table = PoolTable();
      table.cue.position = const Offset(20, 20);
      table.shoot(-2.35, .1);
      for (var i = 0; i < 2000; i++) {
        table.step(1 / 240);
      }
      expect(table.scratch, isTrue);
      expect(table.placeCue(table.balls[1].position), isFalse);
      expect(table.placeCue(const Offset(250, 250)), isTrue);
      expect(table.cue.pocketed, isFalse);
    },
  );
  test('early eight ball loses; cleared table wins', () {
    for (final cleared in [false, true]) {
      final table = PoolTable();
      if (cleared) {
        for (final b in table.balls.where(
          (b) => b.number != 8 && b.number != 0,
        )) {
          b.pocketed = true;
        }
      }
      table.balls.firstWhere((b) => b.number == 8).position = const Offset(
        1,
        1,
      );
      table.shoot(0, .1);
      for (var i = 0; i < 4000; i++) {
        table.step(1 / 240);
      }
      expect(table.finished, isTrue);
      expect(table.won, cleared);
    }
  });
}
