import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models.dart';
import '../../widgets/game_motion.dart';

class GiftCombos {
  final _seen = <String>{};
  final _runs = <(String, String, String, String), (DateTime, int)>{};
  int record(ChatMessage message, DateTime now) {
    if (!message.isGift || (message.id.isNotEmpty && !_seen.add(message.id))) {
      return 0;
    }
    if (_seen.length > 512) _seen.remove(_seen.first);
    _runs.removeWhere(
      (_, run) => now.difference(run.$1) > const Duration(seconds: 6),
    );
    final key = (
      message.sender?.id ?? message.sender?.name ?? '',
      message.giftRecipientId ?? message.giftRecipientName ?? '',
      message.giftNameEn ?? message.text,
      message.giftEmoji!,
    );
    final count = (_runs[key]?.$2 ?? 0) + 1;
    _runs[key] = (now, count);
    return count;
  }

  static int tier(int count) => count >= 50
      ? 3
      : count >= 10
      ? 2
      : count >= 5
      ? 1
      : 0;
}

// One clock for the whole room. Only the isolated paint layers tick.
class RoomMotion extends StatefulWidget {
  const RoomMotion({super.key, required this.child});
  final Widget child;
  @override
  State<RoomMotion> createState() => _MotionState();
}

class _MotionState extends State<RoomMotion>
    with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  Timer? pause;
  @override
  void initState() {
    super.initState();
    clock.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        pause = Timer(const Duration(milliseconds: 900), start);
      }
    });
  }

  void start() {
    if (mounted &&
        TickerMode.valuesOf(context).enabled &&
        gameMotionDuration(context, 1) != Duration.zero) {
      clock.reset();
      clock.animateTo(
        1,
        duration: const Duration(seconds: 3),
        curve: Curves.easeInOutSine,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled ||
        gameMotionDuration(context, 1) == Duration.zero) {
      pause?.cancel();
      clock.stop();
    } else if (!clock.isAnimating && pause?.isActive != true) {
      start();
    }
  }

  @override
  void dispose() {
    pause?.cancel();
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Clock(clock, child: widget.child);
}

class _Clock extends InheritedWidget {
  const _Clock(this.clock, {required super.child});
  final Animation<double> clock;
  @override
  bool updateShouldNotify(_Clock oldWidget) => clock != oldWidget.clock;
}

class RoomGlow extends StatelessWidget {
  const RoomGlow({
    super.key,
    this.child,
    this.scene = 'normal',
    this.host = false,
    this.muted = false,
  });
  final Widget? child;
  final String scene;
  final bool host, muted;
  @override
  Widget build(BuildContext context) {
    final clock = context.dependOnInheritedWidgetOfExactType<_Clock>()?.clock;
    if (clock == null || gameMotionDuration(context, 1) == Duration.zero) {
      return child ?? const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _Glow(clock, child != null, scene, host, muted),
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}

class _Glow extends CustomPainter {
  _Glow(this.clock, this.seat, this.scene, this.host, this.muted)
    : super(repaint: clock);
  final Animation<double> clock;
  final bool seat, host, muted;
  final String scene;
  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value, a = t * math.pi * 2, c = size.center(Offset.zero);
    final paint = Paint();
    if (seat) {
      final r = size.shortestSide / 2 - .6;
      final color = host ? AppColors.gold : AppColors.accent;
      final rect = Rect.fromCircle(center: c, radius: r);
      final angle = a * (muted ? 1 : 2);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = SweepGradient(
          colors: [color, Colors.white, color.withValues(alpha: .1), color],
          transform: GradientRotation(angle),
        ).createShader(rect);
      canvas.drawOval(rect, paint);
      final point = c + Offset.fromDirection(angle + math.pi * 2 / 3, r - 1);
      paint
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = color.withValues(alpha: .36);
      canvas.drawCircle(point, 3 + math.sin(a * 4), paint);
      canvas.drawCircle(point, 1.4, paint..color = Colors.white);
      return;
    }
    final color = switch (scene) {
      'wedding' => AppColors.danger,
      'courtroom' => AppColors.gold,
      'cinema' => AppColors.accent,
      _ => AppColors.primaryAlt,
    };
    for (final side in [-1, 1]) {
      final rect = Rect.fromCircle(
        center: Offset(
          c.dx * (1 + side),
          size.height * (.35 + .22 * math.sin(a + side)),
        ),
        radius: size.width * .66,
      );
      canvas.drawOval(
        rect,
        paint
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: .24), Colors.transparent],
          ).createShader(rect),
      );
    }
    paint.shader = null;
    for (int i = 0; i < 32; i++) {
      final phase = (t + i * .618) % 1;
      final point = Offset(
        size.width * ((i * .382) % 1) + 9 * math.sin(a + i),
        size.height * (1 - phase),
      );
      final alpha =
          math.sin(phase * math.pi) * (.45 + .22 * math.cos(3 * a + i));
      paint.color = (i.isEven ? Colors.white : color).withValues(alpha: alpha);
      if (scene == 'wedding') {
        canvas.drawOval(
          Rect.fromCenter(
            center: point,
            width: 3 + 2 * math.sin(a + i),
            height: 7,
          ),
          paint,
        );
      } else {
        canvas.drawCircle(point, 1 + i % 3 * .45, paint);
      }
    }
    if (scene == 'normal') {
      final p = ((t - .15) / .24).clamp(0.0, 1.0);
      final head = Offset(
        size.width * (1.12 - 1.24 * p),
        size.height * (.04 + .29 * p),
      );
      final tail = head + const Offset(92, -44);
      paint
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: .85 * math.sin(p * math.pi)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromPoints(head, tail));
      canvas.drawLine(head, tail, paint);
    }
  }

  @override
  bool shouldRepaint(_Glow old) =>
      old.clock != clock ||
      old.scene != scene ||
      old.host != host ||
      old.muted != muted ||
      old.seat != seat;
}

class PrizeBurst extends CustomPainter {
  const PrizeBurst(this.t, this.tier);
  final double t;
  final int tier;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final center = size.center(Offset.zero);
    for (int i = 0; i < tier * 24; i++) {
      final p = ((t - i % 5 * .04) / .8).clamp(0.0, 1.0);
      final angle = i * 2.4;
      final point =
          center +
          Offset.fromDirection(
            angle,
            size.shortestSide *
                (.4 + i % 6 * .13) *
                Curves.easeOut.transform(p),
          ) +
          Offset(0, size.height * .35 * p * p);
      paint.color = [
        AppColors.gold,
        AppColors.accent,
        AppColors.danger,
        Colors.white,
      ][i % 4].withValues(alpha: math.sin(p * math.pi));
      canvas.drawLine(
        point,
        point + Offset.fromDirection(angle + p * 8, 6.0 + tier * 2),
        paint..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(PrizeBurst old) => old.t != t || old.tier != tier;
}
