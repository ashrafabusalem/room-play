import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'game_motion.dart';

/// A short selection burst, or a single lap of a live friend's portrait.
/// Only the painted region changes. The child's layout and hit box stay fixed.
class ArcadeAccent extends StatelessWidget {
  const ArcadeAccent({
    super.key,
    required this.child,
    required this.tint,
    this.orbit = false,
  });
  final Widget child;
  final Color tint;
  final bool orbit;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: TweenAnimationBuilder<double>(
      duration: gameMotionDuration(context, orbit ? 1600 : 480),
      tween: Tween(begin: 0, end: 1),
      builder: (_, t, child) => CustomPaint(
        painter: orbit ? _AccentPainter(t, tint, true) : null,
        foregroundPainter: orbit ? null : _AccentPainter(t, tint, false),
        child: orbit
            ? child
            : Transform.scale(
                scale: 1 + .16 * math.sin(t * math.pi * 2) * (1 - t),
                child: child,
              ),
      ),
      child: child,
    ),
  );
}

class _AccentPainter extends CustomPainter {
  const _AccentPainter(this.t, this.tint, this.orbit);
  final double t;
  final Color tint;
  final bool orbit;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final phase = t * 2 * math.pi;
    if (orbit) {
      final radius = size.shortestSide / 2 + 1;
      final rect = Rect.fromCircle(center: center, radius: radius);
      final angle = -.8 + phase;
      canvas.drawArc(
        rect,
        angle,
        math.pi * 1.45,
        false,
        Paint()
          ..shader = SweepGradient(
            transform: GradientRotation(angle),
            colors: [
              tint.withValues(alpha: 0),
              AppColors.primary,
              AppColors.levelPink,
              AppColors.gold,
              Colors.white,
              tint.withValues(alpha: 0),
            ],
            stops: const [0, .2, .52, .68, .725, 1],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1
          ..strokeCap = StrokeCap.round,
      );
      _star(
        canvas,
        center + Offset.fromDirection(angle + math.pi * 1.45, radius),
        4,
        AppColors.gold,
      );
    } else if (t < 1) {
      for (var i = 0; i < 8; i++) {
        final a = (i + .5) * math.pi / 4;
        final p =
            center +
            Offset(math.cos(a) * size.width, math.sin(a) * size.height) *
                (.38 + .34 * Curves.easeOut.transform(t));
        _star(
          canvas,
          p,
          3 * math.sin(math.pi * t),
          i.isEven ? tint : AppColors.gold,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AccentPainter old) =>
      t != old.t || tint != old.tint || orbit != old.orbit;
}

void _star(Canvas c, Offset p, double r, Color color) {
  c.save();
  c.translate(p.dx, p.dy);
  c.drawPath(
    Path()
      ..moveTo(0, -r * 1.4)
      ..quadraticBezierTo(0, 0, r, 0)
      ..quadraticBezierTo(0, 0, 0, r * 1.4)
      ..quadraticBezierTo(0, 0, -r, 0)
      ..quadraticBezierTo(0, 0, 0, -r * 1.4),
    Paint()..color = color,
  );
  c.restore();
}

/// A faceted gold mission star against an indigo sky. The illustration
/// mirrors with the layout and keeps its final frame for reduced motion.
class MissionSky extends StatelessWidget {
  const MissionSky({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: gameMotionDuration(context, 1850),
          builder: (_, t, child) =>
              CustomPaint(painter: _MissionSky(t, rtl), child: child),
          child: child,
        ),
      ),
    );
  }
}

class _MissionSky extends CustomPainter {
  const _MissionSky(this.t, this.rtl);
  final double t;
  final bool rtl;
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final phase = t * math.pi * 2;
    c.save();
    if (rtl) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.heroTo,
            AppColors.heroFrom,
            AppColors.liveCardTo,
          ],
          stops: [0, .32, .72, 1],
        ).createShader(rect),
    );
    for (var i = 0; i < 5; i++) {
      final y = h - 3 + i * 2.0;
      c.drawPath(
        Path()
          ..moveTo(0, y - 29)
          ..cubicTo(
            w * .36,
            y + 12,
            w * .72,
            y + 10 * math.sin(phase + i * .23),
            w,
            y - 28 + i * 6,
          ),
        Paint()
          ..color = AppColors.accent.withValues(alpha: .4 - i * .06)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    for (var i = 0; i < 27; i++) {
      final x = (i * 109.0 + 17 + 24 * t) % w;
      final y = (i * 71.7 + 4) % h;
      if (x > 66 && x < w - 32 && y > 10 && y < h - 10) continue;
      _star(c, Offset(x, y), 1.7 + math.cos(phase * 2 + i), Colors.white70);
    }
    c.translate(37, h / 2 - 3 * math.sin(phase));
    final rotation = -.14 + .28 * math.sin(phase);
    c.rotate(rotation);
    const bounds = Rect.fromLTWH(-26, -26, 52, 52);
    c.drawCircle(
      Offset.zero,
      26,
      Paint()
        ..shader = const RadialGradient(
          colors: [AppColors.levelPink, Colors.transparent],
        ).createShader(bounds),
    );
    c.drawArc(
      const Rect.fromLTWH(-30, -10, 60, 20),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white70,
    );
    final points = List.generate(
      10,
      (i) => Offset.fromDirection(
        i * math.pi / 5 - math.pi / 2,
        i.isEven ? 23 : 12,
      ),
    );
    final star = Path()..addPolygon(points, true);
    c.drawPath(
      star.shift(const Offset(0, 3)),
      Paint()
        ..color = AppColors.warning
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    c.drawPath(
      star,
      Paint()
        ..color = AppColors.gold
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    for (var i = 0; i < 10; i++) {
      c.drawPath(
        Path()
          ..addPolygon([Offset.zero, points[i], points[(i + 1) % 10]], true),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: i.isEven
                ? [Colors.white, AppColors.gold]
                : [AppColors.gold, AppColors.warning],
          ).createShader(bounds),
      );
    }
    c.rotate(-.23);
    c.drawArc(
      const Rect.fromLTWH(-30, -10, 60, 20),
      0,
      math.pi,
      false,
      Paint()
        ..shader = const LinearGradient(
          colors: [Colors.white, AppColors.gold, Colors.white],
        ).createShader(bounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _star(
      c,
      Offset(30 * math.cos(phase), 10 * math.sin(phase)),
      4,
      Colors.white,
    );
    _star(
      c,
      const Offset(-14, -12),
      3 + 1.8 * math.sin(phase * 3),
      Colors.white,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_MissionSky old) => old.t != t || old.rtl != rtl;
}
