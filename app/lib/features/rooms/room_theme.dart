import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';

class WeddingRings extends StatelessWidget {
  const WeddingRings({super.key});
  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _RingsPainter());
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * .065
      ..shader = const LinearGradient(
        colors: [
          AppColors.warning,
          AppColors.gold,
          Colors.white,
          AppColors.gold,
        ],
      ).createShader(rect);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .36, size.height * .58),
        width: size.width * .48,
        height: size.height * .53,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .64, size.height * .52),
        width: size.width * .48,
        height: size.height * .53,
      ),
      paint,
    );
    final diamond = Path()
      ..moveTo(size.width * .64, size.height * .08)
      ..lineTo(size.width * .76, size.height * .2)
      ..lineTo(size.width * .64, size.height * .35)
      ..lineTo(size.width * .52, size.height * .2)
      ..close();
    canvas.drawPath(diamond, Paint()..color = AppColors.gold);
    canvas.drawPath(
      diamond,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_RingsPainter oldDelegate) => false;
}

/// Native artwork stays crisp on every screen size and follows light mode.
class RoomThemeBackdrop extends StatelessWidget {
  const RoomThemeBackdrop({super.key, required this.type});
  final String type;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RoomThemePainter(type, AppPalette.of(context).light),
  );
}

class _RoomThemePainter extends CustomPainter {
  const _RoomThemePainter(this.type, this.light);
  final String type;
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final tint = type == 'wedding'
        ? AppColors.levelPink
        : type == 'courtroom'
        ? AppColors.gold
        : AppColors.danger;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: light
              ? [
                  Color.alphaBlend(
                    tint.withValues(alpha: .16),
                    AppColors.lightSurfaceAlt,
                  ),
                  AppColors.lightSurfaceHigh,
                ]
              : [
                  Color.alphaBlend(tint.withValues(alpha: .24), AppColors.bg),
                  AppColors.bg,
                ],
        ).createShader(rect),
    );
    if (type == 'wedding') {
      final arch = Rect.fromLTWH(
        size.width * .1,
        size.height * .025,
        size.width * .8,
        size.height * .54,
      );
      canvas.drawArc(
        arch,
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.gold.withValues(alpha: .35),
      );
      for (var side = 0; side < 2; side++) {
        for (var i = 0; i < 18; i++) {
          final x =
              (side == 0 ? .025 : .975) * size.width + math.sin(i * 1.7) * 13;
          final y = 50 + i * 23.0;
          canvas.drawCircle(
            Offset(x, y),
            7 + (i % 3) * 3,
            Paint()
              ..color = AppColors.levelPink.withValues(
                alpha: light ? .15 : .12,
              ),
          );
          canvas.drawCircle(
            Offset(x + 5, y - 3),
            4,
            Paint()..color = AppColors.gold.withValues(alpha: .16),
          );
        }
      }
    } else if (type == 'courtroom') {
      final gold = Paint()
        ..color = AppColors.gold.withValues(alpha: light ? .16 : .20);
      for (final x in [.025, .91]) {
        final column = Rect.fromLTWH(
          size.width * x,
          30,
          size.width * .065,
          size.height * .53,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(column, const Radius.circular(4)),
          gold,
        );
        canvas.drawRect(
          Rect.fromLTWH(column.left - 4, column.top - 4, column.width + 8, 6),
          gold,
        );
        canvas.drawRect(
          Rect.fromLTWH(column.left - 4, column.bottom, column.width + 8, 6),
          gold,
        );
      }
      final bench = Rect.fromLTWH(
        size.width * .13,
        size.height * .12,
        size.width * .74,
        size.height * .12,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bench, const Radius.circular(12)),
        Paint()..color = AppColors.warning.withValues(alpha: light ? .05 : .08),
      );
    } else {
      for (var i = 0; i < 7; i++) {
        final edge = size.width * .018 * i;
        final curtain = Paint()
          ..color = AppColors.danger.withValues(alpha: .04 + (6 - i) * .015);
        canvas.drawRect(
          Rect.fromLTWH(edge, 0, size.width * .016, size.height * .65),
          curtain,
        );
        canvas.drawRect(
          Rect.fromLTWH(
            size.width - edge - size.width * .016,
            0,
            size.width * .016,
            size.height * .65,
          ),
          curtain,
        );
      }
      for (var i = 0; i < 18; i++) {
        canvas.drawCircle(
          Offset(size.width * (i + .5) / 18, 7),
          1.5,
          Paint()..color = AppColors.gold.withValues(alpha: .4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RoomThemePainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.light != light;
}
