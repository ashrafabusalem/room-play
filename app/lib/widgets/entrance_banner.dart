import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/appearance_controller.dart';
import '../data/models.dart';
import '../l10n/gen/app_localizations.dart';
import 'avatar.dart';
import 'common.dart';
import 'game_motion.dart';

extension EntranceTheme on EntranceStyle {
  (Color, Color, Color) get colors => switch (this) {
    EntranceStyle.nova => (
      AppColors.primary,
      AppColors.accent,
      AppColors.heroFrom,
    ),
    EntranceStyle.royal => (
      AppColors.warning,
      AppColors.gold,
      AppColors.createCardFrom,
    ),
    EntranceStyle.pulse => (
      AppColors.levelPink,
      AppColors.avatarGradients[2][1],
      AppColors.heroTo,
    ),
    EntranceStyle.off => (
      AppColors.line,
      AppColors.textSecondary,
      AppColors.surface,
    ),
  };

  IconData get icon => switch (this) {
    EntranceStyle.nova => Icons.auto_awesome_rounded,
    EntranceStyle.royal => Icons.workspace_premium_rounded,
    EntranceStyle.pulse => Icons.graphic_eq_rounded,
    EntranceStyle.off => Icons.block_rounded,
  };
}

/// Replays only when the caller supplies a new event key.
class EntranceBanner extends StatelessWidget {
  const EntranceBanner({
    super.key,
    required this.style,
    required this.user,
    this.onComplete,
    this.preview = false,
  });
  final EntranceStyle style;
  final AppUser user;
  final VoidCallback? onComplete;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final reduced = gameMotionDuration(context, 1) == Duration.zero;
    if (style == EntranceStyle.off || (reduced && !preview)) {
      return const SizedBox.shrink();
    }
    final name = user.isMe ? l.entranceYou : user.name;
    return IgnorePointer(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.35,
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            duration: gameMotionDuration(context, preview ? 1800 : 2400),
            onEnd: onComplete,
            tween: Tween(begin: 0, end: 1),
            builder: (_, t, child) {
              if (!preview && t == 1) return const SizedBox.shrink();
              final enter = Curves.easeOutCubic.transform(
                (t / .22).clamp(0, 1),
              );
              final exit = preview
                  ? 0.0
                  : Curves.easeIn.transform(((t - .83) / .17).clamp(0, 1));
              return Opacity(
                opacity: enter * (1 - exit),
                child: Transform.translate(
                  offset: Offset(
                    (rtl ? 1 : -1) * (1 - enter) * 100,
                    -16 * exit,
                  ),
                  child: CustomPaint(
                    painter: _Ribbon(style, t, rtl),
                    child: child,
                  ),
                ),
              );
            },
            child: SizedBox(
              width: 286,
              height: 78,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 14, end: 22),
                child: Row(
                  children: [
                    AvatarCircle(user: user, size: 39),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            textDirection: directionOf(name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              fontSize: 15,
                              height: 1.35,
                            ),
                          ),
                          Text(
                            l.entranceJoined,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 58),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ribbon extends CustomPainter {
  const _Ribbon(this.style, this.t, this.rtl);
  final EntranceStyle style;
  final double t;
  final bool rtl;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width;
    final (base, light, deep) = style.colors;
    final phi = t * 2 * math.pi;
    c.save();
    if (rtl) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(6, 12, w - 6, 66),
      const Radius.circular(27),
    );
    final rect = body.outerRect;
    final paint = Paint();
    c.drawRRect(
      body.inflate(1.5),
      paint
        ..shader = LinearGradient(
          colors: [Colors.white, light, base, light, Colors.white],
          stops: [0, .15, .52, .86, 1],
        ).createShader(rect),
    );
    c.drawRRect(
      body,
      paint
        ..shader = LinearGradient(
          colors: [base, deep, AppColors.surface, deep, base],
          stops: const [0, .22, .53, .76, 1],
        ).createShader(rect),
    );
    c.save();
    c.clipRRect(body);
    for (var i = 0; i < 4; i++) {
      c.drawPath(
        Path()
          ..moveTo(0, 55 + i * 4)
          ..cubicTo(
            w * .32,
            32 + i * 5,
            w * .55,
            96,
            w,
            15 + 9 * i + 12 * math.sin(phi),
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = light.withValues(alpha: .26),
      );
    }
    final sweep = -65 + t * (w + 140);
    c.drawRect(
      rect,
      paint
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(1, .1),
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: .22),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(sweep - 32, 0, 64, 34)),
    );
    c.restore();
    const center = Offset(33.5, 39);
    final ring = Rect.fromCircle(center: center, radius: 25);
    c.drawCircle(
      center,
      26,
      paint..shader = RadialGradient(colors: [deep, base]).createShader(ring),
    );
    for (var i = 0; i < 2; i++) {
      final a = phi * 1.5 + i * math.pi;
      c.drawArc(
        ring,
        a,
        2.35,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.6
          ..shader = SweepGradient(
            transform: GradientRotation(a),
            colors: [base, light, Colors.white, base],
            stops: const [0, .23, .37, 1],
          ).createShader(ring),
      );
      _glint(c, center + Offset.fromDirection(a + 2.35, 25), 5, Colors.white);
    }
    c.translate(w - 46, 39);
    if (style == EntranceStyle.royal) {
      // Bevelled crown rises over two spreading fans of gold feathers.
      final unfold = Curves.easeOut.transform((t * 3).clamp(0, 1));
      for (final side in [-1, 1]) {
        c.save();
        c.scale(side * unfold, 1);
        for (var i = 0; i < 3; i++) {
          c.drawPath(
            Path()
              ..moveTo(9, 6 + i * 2)
              ..quadraticBezierTo(24, 8 + i * 2, 32 - i * 4, -12 + i * 7)
              ..lineTo(10, -2 + i * 4)
              ..close(),
            Paint()..color = Color.lerp(light, base, i / 3)!,
          );
        }
        c.restore();
      }
      c.translate(0, -2 * math.sin(phi));
      c.drawPath(
        Path()
          ..moveTo(-12, 8)
          ..lineTo(-16, -9)
          ..lineTo(-7, -3)
          ..lineTo(0, -16)
          ..lineTo(7, -3)
          ..lineTo(16, -9)
          ..lineTo(12, 8)
          ..close(),
        paint
          ..shader = const LinearGradient(
            colors: [
              AppColors.warning,
              Colors.white,
              AppColors.gold,
              AppColors.warning,
            ],
          ).createShader(const Rect.fromLTWH(-16, -16, 32, 24)),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, 10, 24, 3),
          const Radius.circular(2),
        ),
        Paint()..color = light,
      );
      _glint(c, Offset.zero, 5, AppColors.levelPink);
      _glint(c, const Offset(0, -16), 4 + 2 * math.sin(phi * 3), Colors.white);
    } else if (style == EntranceStyle.pulse) {
      for (var i = -6; i <= 6; i++) {
        final h = (1 - i.abs() / 8) * (10 + 8 * math.cos(i * 1.4 - phi * 5));
        c.drawLine(
          Offset(i * 4.0, -h),
          Offset(i * 4.0, h),
          Paint()
            ..color = Color.lerp(light, Colors.white, h / 18)!
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      }
    } else {
      c.rotate(-.5);
      for (final front in [false, true]) {
        c.drawArc(
          const Rect.fromLTWH(-30, -9, 60, 18),
          front ? 0 : math.pi,
          math.pi,
          false,
          Paint()
            ..color = light
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        if (!front) {
          c.drawCircle(
            Offset.zero,
            17,
            paint
              ..shader = const RadialGradient(
                center: Alignment(-.42, -.52),
                radius: .82,
                colors: [
                  Colors.white,
                  AppColors.accent,
                  AppColors.primary,
                  AppColors.heroFrom,
                ],
              ).createShader(const Rect.fromLTWH(-17, -17, 34, 34)),
          );
        }
      }
      _glint(c, Offset(30 * math.cos(phi), 9 * math.sin(phi)), 6, Colors.white);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Ribbon old) =>
      old.t != t || old.rtl != rtl || old.style != style;
}

void _glint(Canvas c, Offset p, double r, Color color) {
  c.save();
  c.translate(p.dx, p.dy);
  c.drawPath(
    Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..quadraticBezierTo(0, 0, 0, r)
      ..quadraticBezierTo(0, 0, -r, 0)
      ..quadraticBezierTo(0, 0, 0, -r),
    Paint()..color = color,
  );
  c.restore();
}
