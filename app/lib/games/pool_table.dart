import 'dart:math' as math;
import 'dart:ui';

import 'pool_rules.dart';

class PoolBall {
  PoolBall(this.number, this.position);
  final int number;
  Offset position;
  Offset velocity = Offset.zero;
  bool pocketed = false;
  double roll = 0;
  double fall = 1;
  double returnProgress = 1;
  int? returnOrder;
}

class PoolAim {
  const PoolAim(this.end, this.hit, this.objectDirection);
  final Offset end;
  final PoolBall? hit;
  final Offset? objectDirection;
}

class PoolTable {
  PoolTable({this.match = false}) {
    reset();
  }
  final bool match;
  static const width = 1000.0, height = 500.0, radius = 13.0;
  static const fixedStep = 1 / 240;
  static const pockets = [
    Offset(0, 0),
    Offset(500, 0),
    Offset(1000, 0),
    Offset(0, 500),
    Offset(500, 500),
    Offset(1000, 500),
  ];
  final List<PoolBall> balls = [];
  PoolRules rules = PoolRules();
  bool moving = false, finished = false, won = false, scratch = false;
  double _accumulator = 0;
  Offset _spin = Offset.zero, _shotDirection = Offset.zero;
  Set<int> _before = {};
  final List<int> _pots = [];
  final Set<int> _rails = {};
  int? _firstHit, _eightPocket, calledPocket;
  bool _railAfter = false;
  double impact = 0;
  int pocketEvents = 0;
  PoolBall get cue => balls.first;
  bool get placing => scratch || (match && rules.ballInHand);
  bool get animating =>
      moving ||
      balls.any(
        (b) =>
            b.pocketed &&
            (b.fall < 1 || (b.number != 0 && b.returnProgress < 1)),
      );
  Set<int> get remaining => balls
      .where((b) => !b.pocketed && b.number != 0)
      .map((b) => b.number)
      .toSet();

  void reset() {
    balls.clear();
    balls.add(PoolBall(0, const Offset(240, 250)));
    const numbers = [1, 9, 2, 3, 8, 10, 11, 4, 12, 5, 6, 13, 7, 14, 15];
    var i = 0;
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col <= row; col++) {
        balls.add(
          PoolBall(
            numbers[i++],
            Offset(700 + row * 22.6, 250 + (col - row / 2) * 26.1),
          ),
        );
      }
    }
    rules = PoolRules();
    moving = finished = won = scratch = false;
    _accumulator = 0;
    calledPocket = null;
    impact = 0;
    pocketEvents = 0;
  }

  bool placeCue(Offset p) {
    if (!placing ||
        moving ||
        finished ||
        !p.dx.isFinite ||
        !p.dy.isFinite ||
        p.dx < radius ||
        p.dx > width - radius ||
        p.dy < radius ||
        p.dy > height - radius) {
      return false;
    }
    if (pockets.any((q) => (q - p).distance < 38) ||
        balls
            .skip(1)
            .any(
              (b) => !b.pocketed && (b.position - p).distance < radius * 2 + 1,
            )) {
      return false;
    }
    cue.position = p;
    cue.velocity = Offset.zero;
    cue.pocketed = false;
    cue.fall = 1;
    scratch = false;
    rules.ballInHand = false;
    return true;
  }

  bool shoot(double angle, double power, {Offset spin = Offset.zero}) {
    if (moving ||
        finished ||
        placing ||
        !angle.isFinite ||
        !power.isFinite ||
        !spin.dx.isFinite ||
        !spin.dy.isFinite) {
      return false;
    }
    _before = remaining;
    _pots.clear();
    _rails.clear();
    _firstHit = null;
    _eightPocket = null;
    _railAfter = false;
    _spin = spin.distance > 1 ? spin / spin.distance : spin;
    _shotDirection = Offset(math.cos(angle), math.sin(angle));
    cue.velocity = _shotDirection * (90.0 + power.clamp(0.0, 1.0) * 1310);
    moving = true;
    _accumulator = 0;
    impact = power;
    rules.foul = null;
    return true;
  }

  PoolAim aim(double angle) {
    final d = Offset(math.cos(angle), math.sin(angle));
    var distance = 2000.0;
    for (final t in [
      if (d.dx > 0) (width - radius - cue.position.dx) / d.dx,
      if (d.dx < 0) (radius - cue.position.dx) / d.dx,
      if (d.dy > 0) (height - radius - cue.position.dy) / d.dy,
      if (d.dy < 0) (radius - cue.position.dy) / d.dy,
    ]) {
      if (t >= 0 && t < distance) distance = t;
    }
    PoolBall? hit;
    for (final b in balls.skip(1).where((b) => !b.pocketed)) {
      final rel = b.position - cue.position;
      final projection = rel.dx * d.dx + rel.dy * d.dy;
      final perpendicular = rel.distanceSquared - projection * projection;
      if (projection <= 0 || perpendicular > 4 * radius * radius) continue;
      final t =
          projection -
          math.sqrt(math.max(0, 4 * radius * radius - perpendicular));
      if (t >= 0 && t < distance) {
        distance = t;
        hit = b;
      }
    }
    final end = cue.position + d * distance;
    final delta = hit == null ? null : hit.position - end;
    return PoolAim(
      end,
      hit,
      delta == null || delta.distance == 0 ? null : delta / delta.distance,
    );
  }

  void step(double elapsed) {
    if (elapsed <= 0 || !elapsed.isFinite) return;
    impact = 0;
    final frame = elapsed.clamp(0.0, .1);
    for (final b in balls.where((b) => b.pocketed && b.fall < 1)) {
      b.fall = (b.fall + frame * 3.5).clamp(0.0, 1.0);
    }
    for (final b in balls.where(
      (b) => b.number != 0 && b.pocketed && b.fall >= 1,
    )) {
      b.returnProgress = (b.returnProgress + frame / 1.4).clamp(0.0, 1.0);
    }
    if (!moving) return;
    _accumulator += frame;
    while (_accumulator + 1e-10 >= fixedStep && moving) {
      _tick(fixedStep);
      _accumulator -= fixedStep;
    }
  }

  void _tick(double dt) {
    for (final b in balls.where((b) => !b.pocketed)) {
      b.position += b.velocity * dt;
      b.roll += b.velocity.distance * dt / radius;
      final speed = b.velocity.distance;
      b.velocity = speed < 75 * dt
          ? Offset.zero
          : b.velocity * ((speed - 75 * dt) / speed);
      final pocket = pockets.indexWhere((p) => (p - b.position).distance < 29);
      if (pocket >= 0) {
        b.pocketed = true;
        b.fall = 0;
        b.returnProgress = 0;
        b.returnOrder = balls
            .where((other) => other.number != 0 && other.pocketed && other != b)
            .length;
        b.velocity = Offset.zero;
        _pots.add(b.number);
        pocketEvents++;
        if (b.number == 0) scratch = true;
        if (b.number == 8) _eightPocket = pocket;
        continue;
      }
      final p = b.position, v = b.velocity;
      var x = p.dx, y = p.dy, vx = v.dx, vy = v.dy;
      bool bounced = false;
      final topGap = x < 32 || x > 968 || (x - 500).abs() < 26;
      final sideGap = y < 32 || y > 468;
      if (x < radius && (!sideGap || x < -12)) {
        x = radius;
        vx = vx.abs() * .86;
        bounced = true;
      }
      if (x > width - radius && (!sideGap || x > width + 12)) {
        x = width - radius;
        vx = -vx.abs() * .86;
        bounced = true;
      }
      if (y < radius && (!topGap || y < -12)) {
        y = radius;
        vy = vy.abs() * .86;
        bounced = true;
      }
      if (y > height - radius && (!topGap || y > height + 12)) {
        y = height - radius;
        vy = -vy.abs() * .86;
        bounced = true;
      }
      if (bounced) {
        _rails.add(b.number);
        if (_firstHit != null) _railAfter = true;
        impact = math.max(impact, v.distance / 1400);
        if (b.number == 0) {
          final tangent = Offset(-vy, vx) * (_spin.dx * .12);
          vx += tangent.dx;
          vy += tangent.dy;
          _spin *= .5;
        }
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
        final distance = delta.distance;
        if (distance >= 2 * radius) continue;
        final n = distance < .00001 ? const Offset(1, 0) : delta / distance;
        final correction = n * ((2 * radius - distance) / 2 + .0001);
        a.position -= correction;
        b.position += correction;
        final relative = a.velocity - b.velocity;
        final impulse = relative.dx * n.dx + relative.dy * n.dy;
        if (impulse <= 0) continue;
        a.velocity -= n * impulse * .985;
        b.velocity += n * impulse * .985;
        impact = math.max(impact, impulse / 1400);
        if (a.number == 0 && _firstHit == null) {
          _firstHit = b.number;
          // Controlled follow/draw and side-spin approximation after impact.
          a.velocity +=
              _shotDirection * (-_spin.dy * impulse * .32) +
              Offset(-n.dy, n.dx) * (_spin.dx * impulse * .10);
          _spin *= .35;
        }
      }
    }
    _spin *= math.exp(-dt * .45);
    moving = balls.any((b) => !b.pocketed && b.velocity.distance > .01);
    if (!moving) _resolve();
  }

  void _resolve() {
    if (match) {
      final wasBreak = rules.breakShot;
      rules.resolve(
        before: _before,
        pots: _pots,
        firstHit: _firstHit,
        railAfterContact: _railAfter,
        breakRails: _rails.where((n) => n != 0).length,
        eightPocket: _eightPocket,
        calledPocket: calledPocket,
      );
      if (wasBreak && _pots.contains(8)) _spotEight();
      finished = rules.winner != null;
      won = rules.winner == 0;
    } else if (_pots.contains(8)) {
      finished = true;
      won = remaining.isEmpty && !scratch;
    }
    calledPocket = null;
  }

  void _spotEight() {
    final eight = balls.firstWhere((b) => b.number == 8);
    for (var x = 700.0; x >= 40; x -= 2 * radius + 1) {
      final p = Offset(x, 250);
      if (balls.every(
        (b) => b.pocketed || (b.position - p).distance > 2 * radius + 1,
      )) {
        eight.position = p;
        eight.pocketed = false;
        eight.fall = 1;
        return;
      }
    }
  }
}
