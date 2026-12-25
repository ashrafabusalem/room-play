import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'game_motion.dart';

/// A pair of light trails follows the actual outline. Repaint just the frame
/// so the art, links and text stay fixed while the light travels.
class ArcadeFrame extends StatefulWidget {
  const ArcadeFrame({
    super.key,
    required this.child,
    required this.radius,
    this.tint = AppColors.accent,
    this.banner = false,
    this.active = true,
    this.step = 0,
    this.replayKey,
  });

  final Widget child;
  final double radius;
  final Color tint;
  final bool banner;
  final bool active;
  final int step;
  final Object? replayKey;

  @override
  State<ArcadeFrame> createState() => _ArcadeFrameState();
}

class _ArcadeFrameState extends State<ArcadeFrame>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this);
  bool _enabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowed =
        gameMotionDuration(context, 1) != Duration.zero &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    if (_enabled == allowed) return;
    _enabled = allowed;
    _play();
  }

  @override
  void didUpdateWidget(ArcadeFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.replayKey != widget.replayKey) {
      _play();
    }
  }

  void _play({bool tap = false}) {
    if (!_enabled || !widget.active) {
      _motion.stop();
      return;
    }
    _motion.duration = Duration(
      milliseconds: tap
          ? 540
          : widget.banner
          ? 3200
          : 1650 + widget.step * 130,
    );
    _motion.forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _EdgeLights(
      _motion,
      widget.tint,
      widget.radius,
      widget.banner,
      Directionality.of(context) == TextDirection.rtl,
      _enabled && widget.active,
      widget.step,
    );
    return Listener(
      onPointerDown: widget.banner ? null : (_) => _play(tap: true),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(child: CustomPaint(painter: frame)),
            ),
          ),
        ],
      ),
    );
  }
}

class _EdgeLights extends CustomPainter {
  _EdgeLights(
    this.motion,
    this.tint,
    this.radius,
    this.banner,
    this.rtl,
    this.active,
    this.step,
  ) : super(repaint: motion);

  final Animation<double> motion;
  final Color tint;
  final double radius;
  final bool banner, rtl, active;
  final int step;

  @override
  void paint(Canvas c, Size size) {
    if (size.shortestSide < 6) return;
    final rect = Offset.zero & size;
    final frame = RRect.fromRectAndRadius(
      rect.deflate(1),
      Radius.circular(radius),
    ).scaleRadii();
    final delay = step * .065;
    final t = active
        ? ((motion.value - delay) / (1 - delay)).clamp(0.0, 1.0)
        : 1.0;
    final energy = math.sin(math.pi * t);
    c.save();
    if (rtl) {
      c.translate(size.width, 0);
      c.scale(-1, 1);
    }
    c.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint.withValues(alpha: .81),
            tint.withValues(alpha: .16),
            AppColors.primaryAlt.withValues(alpha: .36),
            tint.withValues(alpha: .76),
          ],
        ).createShader(rect),
    );
    if (energy > .001) {
      c.clipRRect(frame.inflate(1));
      final outline = (Path()..addRRect(frame)).computeMetrics().first;
      final length = outline.length;
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final i in [0, 1]) {
        final head = ((t * (banner ? 2 : 1) + i * .5) % 1) * length;
        final color = i == 0
            ? tint
            : (banner ? AppColors.levelPink : AppColors.primaryAlt);
        final trail = Path();
        final start = head - length * .16;
        if (start < 0) {
          trail.addPath(
            outline.extractPath(length + start, length),
            Offset.zero,
          );
        }
        trail.addPath(
          outline.extractPath(math.max(0, start), head),
          Offset.zero,
        );
        for (final width in [12.0, 6.0, 2.5]) {
          c.drawPath(
            trail,
            glow
              ..strokeWidth = width
              ..color = color.withValues(
                alpha: energy * (width > 3 ? .13 : .86),
              ),
          );
        }
        final tip = outline.getTangentForOffset(head)!.position;
        final r = banner ? 19.0 : 10.0;
        c.drawCircle(
          tip,
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: energy),
                color.withValues(alpha: energy * .62),
                color.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: tip, radius: r)),
        );
        c.drawCircle(
          tip,
          2.6,
          Paint()..color = Colors.white.withValues(alpha: energy),
        );
      }
      if (banner) {
        // Keep particles on the artwork side, away from the title and CTA.
        for (var i = 0; i < 12; i++) {
          final p = (t + i * .33) % 1;
          final x =
              size.width * (.63 + .34 * ((i * 7) % 13) / 13) +
              math.sin(i + t * 6) * 7;
          final y = size.height * (1 - p);
          final r = (i % 3 + 2) * math.sin(math.pi * p);
          c.drawPath(
            Path()
              ..moveTo(x, y - 1.5 * r)
              ..quadraticBezierTo(x, y, x + r, y)
              ..quadraticBezierTo(x, y, x, y + 1.5 * r)
              ..quadraticBezierTo(x, y, x - r, y)
              ..quadraticBezierTo(x, y, x, y - 1.5 * r),
            Paint()
              ..color = (i.isEven ? Colors.white : AppColors.gold).withValues(
                alpha: energy * .88,
              ),
          );
        }
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_EdgeLights old) =>
      old.motion != motion ||
      old.tint != tint ||
      old.radius != radius ||
      old.banner != banner ||
      old.rtl != rtl ||
      old.active != active ||
      old.step != step;
}
