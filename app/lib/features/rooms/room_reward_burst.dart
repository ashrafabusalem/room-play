import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/game_motion.dart';
import '../../l10n/gen/app_localizations.dart';

class RoomRewardBurst extends StatelessWidget {
  const RoomRewardBurst({
    super.key,
    required this.amount,
    required this.onComplete,
  });
  final int amount;
  final VoidCallback onComplete;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: gameMotionDuration(context, 1000),
      onEnd: onComplete,
      builder: (context, progress, _) => CustomPaint(
        key: const ValueKey('room-reward-burst'),
        painter: _GoldFlight(progress),
        child: Center(
          child: Opacity(
            opacity: (1 - progress).clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  AppLocalizations.of(context).roomRewardClaimed(amount),
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GoldFlight extends CustomPainter {
  const _GoldFlight(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 10; i++) {
      final t = ((progress - i * .025) / .7).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final start = Offset(size.width - 38, size.height - 38);
      final target = Offset(size.width * .45, size.height * .27);
      final point =
          Offset.lerp(start, target, Curves.easeOutCubic.transform(t))! +
          Offset(
            math.sin(t * math.pi) * (i - 5) * 13,
            -math.sin(t * math.pi) * 75,
          );
      final paint = Paint()
        ..color = AppColors.gold.withValues(alpha: 1 - t * .6);
      canvas.drawCircle(point, 6, paint);
      canvas.drawCircle(
        point,
        3,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white.withValues(alpha: .6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GoldFlight oldDelegate) =>
      oldDelegate.progress != progress;
}
