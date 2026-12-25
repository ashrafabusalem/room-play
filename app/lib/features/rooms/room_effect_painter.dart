import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Full-room animations painted without emoji sprites.
class RoomEffectPainter extends CustomPainter {
  const RoomEffectPainter(this.effect, this.progress);

  final String effect;
  final double progress;

  static const _colors = [
    AppColors.primary,
    AppColors.accent,
    AppColors.gold,
    AppColors.levelPink,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (effect == 'fireworks') {
      for (var burst = 0; burst < 4; burst++) {
        final local = ((progress - burst * .11) / .65).clamp(0.0, 1.0);
        if (local == 0) continue;
        final center = Offset(
          size.width * (.22 + (burst % 3) * .27),
          size.height * (.22 + (burst % 2) * .35),
        );
        for (var ray = 0; ray < 20; ray++) {
          final angle = ray * math.pi / 10 + burst * .23;
          final direction = Offset(math.cos(angle), math.sin(angle));
          final end = center + direction * (size.shortestSide * .3 * local);
          final color = _colors[(burst + ray) % _colors.length].withValues(
            alpha: 1 - local,
          );
          canvas.drawLine(
            end - direction * 14,
            end,
            Paint()
              ..color = color
              ..strokeWidth = 2.5,
          );
          canvas.drawCircle(end, 2, Paint()..color = color);
        }
      }
    } else if (effect == 'aurora') {
      final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
      for (var ribbon = 0; ribbon < 5; ribbon++) {
        final path = Path();
        for (var step = 0; step <= 24; step++) {
          final y = step / 24 * size.height;
          final x =
              size.width * (.16 + ribbon * .16) +
              math.sin(y / size.height * math.pi * 3 + progress * 5 + ribbon) *
                  size.width *
                  .13;
          if (step == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = _colors[ribbon % 2].withValues(alpha: alpha * .55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .08
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
        );
      }
    } else if (effect == 'bubbles') {
      final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
      for (var i = 0; i < 42; i++) {
        final radius = 8.0 + (i % 5) * 5;
        final x =
            size.width * ((i * .61803398875) % 1) +
            math.sin(progress * 7 + i) * 13;
        final y =
            (size.height * (1.12 - (i % 7) * .10) -
                progress * size.height * 1.22) %
            (size.height + radius * 2);
        canvas.drawCircle(
          Offset(x, y),
          radius,
          Paint()
            ..color = _colors[i % 2].withValues(alpha: alpha * .38)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    } else if (effect == 'comets') {
      final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
      for (var i = 0; i < 20; i++) {
        final travel = (progress * 1.8 + i * .13) % 1.3;
        final head = Offset(
          size.width * (travel - .2),
          size.height * ((i * .37) % 1) + travel * size.height * .18,
        );
        final tail = head - Offset(size.width * .18, size.height * .09);
        canvas.drawLine(
          tail,
          head,
          Paint()
            ..color = _colors[i % _colors.length].withValues(alpha: alpha)
            ..strokeWidth = 2.5 + (i % 3)
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          head,
          3.5,
          Paint()..color = AppColors.textPrimary.withValues(alpha: alpha),
        );
      }
    } else if (effect == 'spotlight') {
      final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
      for (var i = 0; i < 5; i++) {
        final origin = Offset(size.width * (i + .5) / 5, -12);
        final drift =
            math.sin(progress * math.pi * 3 + i * 1.4) * size.width * .25;
        final end = Offset(origin.dx + drift, size.height * .92);
        final width = size.width * .22;
        final path = Path()
          ..moveTo(origin.dx, origin.dy)
          ..lineTo(end.dx - width, end.dy)
          ..quadraticBezierTo(end.dx, end.dy + 25, end.dx + width, end.dy)
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = _colors[i % 2].withValues(alpha: alpha * .16),
        );
      }
    } else if (effect == 'petals') {
      final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
      for (var i = 0; i < 38; i++) {
        final fall = (progress * 1.25 + i * .071) % 1.3;
        final x =
            size.width * ((i * .61803398875) % 1) +
            math.sin(progress * 8 + i) * 26;
        final y = size.height * (fall - .15);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(progress * 5 + i);
        final path = Path()
          ..moveTo(0, -9)
          ..quadraticBezierTo(12, 0, 0, 11)
          ..quadraticBezierTo(-8, 0, 0, -9);
        canvas.drawPath(
          path,
          Paint()
            ..color = _colors[i.isEven ? 3 : 0].withValues(alpha: alpha * .75),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant RoomEffectPainter oldDelegate) =>
      effect != oldDelegate.effect || progress != oldDelegate.progress;
}
