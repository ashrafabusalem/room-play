import 'dart:math' as math;
import 'dart:ui';

class PoolBall {
  PoolBall(this.number, this.position);
  final int number;
  Offset position;
  Offset velocity = Offset.zero;
  bool pocketed = false;
}

/// Local practice simulation. It never awards currency or submits match results.
class PoolTable {
  static const width = 1000.0;
  static const height = 500.0;
  static const radius = 12.0;
  static const pockets = [
    Offset(0, 0),
    Offset(500, 0),
    Offset(1000, 0),
    Offset(0, 500),
    Offset(500, 500),
    Offset(1000, 500),
  ];
  final List<PoolBall> balls = [];
  bool moving = false;
  bool finished = false;
  bool won = false;
  bool scratch = false;
  PoolTable() {
    reset();
  }
  PoolBall get cue => balls.first;

  void reset() {
    balls.clear();
    balls.add(PoolBall(0, const Offset(250, 250)));
    const numbers = [1, 9, 2, 3, 8, 10, 11, 4, 12, 5, 6, 13, 7, 14, 15];
    var i = 0;
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col <= row; col++) {
        balls.add(
          PoolBall(
            numbers[i++],
            Offset(700 + row * 21.1, 250 + (col - row / 2) * 24.4),
          ),
        );
      }
    }
    moving = finished = won = scratch = false;
  }

  bool placeCue(Offset point) {
    if (!scratch ||
        moving ||
        finished ||
        point.dx < radius ||
        point.dx > width - radius ||
        point.dy < radius ||
        point.dy > height - radius) {
      return false;
    }
    if (pockets.any((p) => (p - point).distance < 30) ||
        balls
            .skip(1)
            .any(
              (b) =>
                  !b.pocketed && (b.position - point).distance < radius * 2 + 1,
            )) {
      return false;
    }
    cue.position = point;
    cue.velocity = Offset.zero;
    cue.pocketed = false;
    scratch = false;
    return true;
  }

  void shoot(double angle, double power) {
    if (moving || finished || scratch || !angle.isFinite || !power.isFinite) {
      return;
    }
    final speed = 150.0 + power.clamp(0.0, 1.0) * 1000.0;
    cue.velocity = Offset(math.cos(angle), math.sin(angle)) * speed;
    moving = true;
  }

  void step(double elapsed) {
    if (!moving || elapsed <= 0 || !elapsed.isFinite) return;
    final count = (elapsed.clamp(0, 0.05) * 240).ceil();
    final dt = elapsed.clamp(0, 0.05) / count;
    for (var k = 0; k < count; k++) {
      for (final b in balls.where((b) => !b.pocketed)) {
        b.position += b.velocity * dt;
        b.velocity *= math.exp(-1.1 * dt);
        if (b.velocity.distance < 4) b.velocity = Offset.zero;
        if (pockets.any((p) => (p - b.position).distance < 25)) {
          b.pocketed = true;
          b.velocity = Offset.zero;
          if (b.number == 0) scratch = true;
          if (b.number == 8) {
            finished = true;
            won = balls
                .where((b) => b.number != 0 && b.number != 8)
                .every((b) => b.pocketed);
          }
          continue;
        }
        var x = b.position.dx, y = b.position.dy;
        var vx = b.velocity.dx, vy = b.velocity.dy;
        if (x < radius) {
          x = radius;
          vx = vx.abs() * .85;
        }
        if (x > width - radius) {
          x = width - radius;
          vx = -vx.abs() * .85;
        }
        if (y < radius) {
          y = radius;
          vy = vy.abs() * .85;
        }
        if (y > height - radius) {
          y = height - radius;
          vy = -vy.abs() * .85;
        }
        b.position = Offset(x, y);
        b.velocity = Offset(vx, vy);
      }
      for (var i = 0; i < balls.length; i++) {
        final a = balls[i];
        if (a.pocketed) continue;
        for (var j = i + 1; j < balls.length; j++) {
          final b = balls[j];
          if (b.pocketed) continue;
          final delta = b.position - a.position;
          final d = delta.distance;
          if (d >= radius * 2) continue;
          final n = d < .0001 ? const Offset(1, 0) : delta / d;
          final correction = n * ((radius * 2 - d) / 2 + .001);
          a.position -= correction;
          b.position += correction;
          final relative = a.velocity - b.velocity;
          final impulse = relative.dx * n.dx + relative.dy * n.dy;
          if (impulse > 0) {
            a.velocity -= n * impulse * .98;
            b.velocity += n * impulse * .98;
          }
        }
      }
    }
    moving = balls.any((b) => !b.pocketed && b.velocity != Offset.zero);
    if (!moving && finished && scratch) won = false;
  }
}
