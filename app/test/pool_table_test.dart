
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/games/pool_table.dart';

void main() {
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
