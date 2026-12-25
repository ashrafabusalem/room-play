import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../games/pool_table.dart';

const poolCanvasSize = Size(1100, 600);
const poolInset = Offset(50, 50);

/// Static rails and felt are isolated from the moving balls by a repaint boundary.
class PoolClothPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1100, size.height / 600);
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7, 7, 1086, 586),
      const Radius.circular(52),
    );
    canvas.drawShadow(Path()..addRRect(frame), AppColors.bg, 18, true);
    canvas.drawRRect(
      frame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.textTertiary,
            AppColors.surfaceHigh,
            AppColors.bg,
            AppColors.surfaceHigh,
          ],
        ).createShader(frame.outerRect),
    );
    canvas.drawRRect(
      frame.deflate(4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.gold.withValues(alpha: .4),
    );
    final rail = RRect.fromRectAndRadius(
      const Rect.fromLTWH(21, 21, 1058, 558),
      const Radius.circular(40),
    );
    canvas.drawRRect(
      rail,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.surfaceHigh,
            AppColors.bgElevated,
            AppColors.surfaceHigh,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rail.outerRect),
    );
    canvas.save();
    canvas.translate(50, 50);
    const cloth = Rect.fromLTWH(0, 0, 1000, 500);
    canvas.drawRect(
      cloth,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.4),
          radius: 1.1,
          colors: [
            AppColors.micActive,
            Color.lerp(AppColors.micActive, AppColors.bg, .48)!,
          ],
        ).createShader(cloth),
    );
    canvas.save();
    canvas.clipRect(cloth);
    final grain = Paint()
      ..color = AppColors.textPrimary.withValues(alpha: .022)
      ..strokeWidth = .7;
    for (var y = 0.0; y < 500; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(1000, y), grain);
    }
    final random = math.Random(12);
    for (var i = 0; i < 2800; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * 1000, random.nextDouble() * 500),
        .55,
        grain,
      );
    }
    final line = Paint()
      ..color = AppColors.textPrimary.withValues(alpha: .09)
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(250, 0), const Offset(250, 500), line);
    canvas.drawCircle(
      const Offset(250, 250),
      3,
      line..style = PaintingStyle.fill,
    );
    canvas.drawCircle(const Offset(700, 250), 3, line);
    // Subtle cloth emblem, drawn without text so it remains crisp at any scale.
    canvas.drawCircle(
      const Offset(500, 250),
      56,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.textPrimary.withValues(alpha: .045),
    );
    for (final y in [234.0, 267.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(500, y), width: 28, height: 30),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.textPrimary.withValues(alpha: .055),
      );
    }
    canvas.restore();
    final cushion = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.micActive, AppColors.bgElevated],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(const Rect.fromLTWH(0, -16, 1000, 24));
    for (final segment in [
      [35.0, 472.0],
      [528.0, 965.0],
    ]) {
      final a = segment[0], b = segment[1];
      final path = Path()
        ..moveTo(a, -16)
        ..lineTo(b, -16)
        ..lineTo(b - 12, 8)
        ..lineTo(a + 12, 8)
        ..close();
      canvas.drawPath(path, cushion);
      canvas.save();
      canvas.translate(0, 500);
      canvas.scale(1, -1);
      canvas.drawPath(path, cushion);
      canvas.restore();
      canvas.drawLine(
        Offset(a + 12, 8),
        Offset(b - 12, 8),
        Paint()
          ..color = AppColors.success.withValues(alpha: .32)
          ..strokeWidth = 1.5,
      );
    }
    for (final x in [0.0, 1000.0]) {
      canvas.save();
      canvas.translate(x, 0);
      if (x > 0) canvas.scale(-1, 1);
      canvas.drawPath(
        Path()
          ..moveTo(-16, 35)
          ..lineTo(8, 47)
          ..lineTo(8, 453)
          ..lineTo(-16, 465)
          ..close(),
        Paint()..color = Color.lerp(AppColors.micActive, AppColors.bg, .22)!,
      );
      canvas.restore();
    }
    for (final p in PoolTable.pockets) {
      canvas.drawCircle(
        p,
        35,
        Paint()
          ..shader = const RadialGradient(
            colors: [AppColors.bg, AppColors.bg, AppColors.textTertiary],
            stops: [0, .72, 1],
          ).createShader(Rect.fromCircle(center: p, radius: 35)),
      );
      canvas.drawCircle(p, 28, Paint()..color = AppColors.bg);
      canvas.drawArc(
        Rect.fromCircle(center: p, radius: 31),
        .15,
        2.4,
        false,
        Paint()
          ..color = AppColors.gold.withValues(alpha: .30)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }
    for (final x in [125.0, 250.0, 375.0, 625.0, 750.0, 875.0]) {
      for (final y in [-29.0, 529.0]) {
        _diamond(canvas, Offset(x, y));
      }
    }
    for (final y in [125.0, 250.0, 375.0]) {
      _diamond(canvas, Offset(-29, y));
      _diamond(canvas, Offset(1029, y));
    }
    canvas.restore();
    canvas.restore();
  }

  void _diamond(Canvas c, Offset p) {
    c.drawPath(
      Path()
        ..moveTo(p.dx, p.dy - 4)
        ..lineTo(p.dx + 3, p.dy)
        ..lineTo(p.dx, p.dy + 4)
        ..lineTo(p.dx - 3, p.dy)
        ..close(),
      Paint()..color = AppColors.gold.withValues(alpha: .7),
    );
  }

  @override
  bool shouldRepaint(covariant PoolClothPainter oldDelegate) => false;
}

class PoolActionPainter extends CustomPainter {
  PoolActionPainter(this.table, this.angle, this.pull, this.strike);
  final PoolTable table;
  final double angle, pull, strike;
  static const colors = [
    AppColors.gold,
    AppColors.accent,
    AppColors.danger,
    AppColors.primary,
    AppColors.warning,
    AppColors.success,
    AppColors.levelPink,
  ];
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 1100, size.height / 600);
    c.translate(50, 50);
    if (!table.moving && !table.finished && !table.placing) {
      final prediction = table.aim(angle), start = table.cue.position;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final valid =
          prediction.hit == null ||
          !table.match ||
          table.rules.legalTarget(prediction.hit!.number, table.remaining);
      final color = valid ? AppColors.textPrimary : AppColors.danger;
      final distance = (prediction.end - start).distance;
      for (var d = 22.0; d < distance; d += 13) {
        c.drawLine(
          start + dir * d,
          start + dir * math.min(d + 5, distance),
          Paint()
            ..color = color.withValues(alpha: .45)
            ..strokeWidth = 1.7,
        );
      }
      c.drawCircle(
        prediction.end,
        PoolTable.radius,
        Paint()
          ..color = color.withValues(alpha: .65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      if (prediction.hit != null) {
        final n = prediction.objectDirection!;
        c.drawLine(
          prediction.hit!.position,
          prediction.hit!.position + n * 90,
          Paint()
            ..color = color.withValues(alpha: .65)
            ..strokeWidth = 2,
        );
        final dot = dir.dx * n.dx + dir.dy * n.dy;
        final tangent = dir - n * dot;
        if (tangent.distance > .05) {
          c.drawLine(
            prediction.end,
            prediction.end + tangent * 65,
            Paint()
              ..color = AppColors.accent.withValues(alpha: .6)
              ..strokeWidth = 2,
          );
        }
      }
      c.save();
      c.translate(start.dx, start.dy);
      c.rotate(angle);
      final retreat = 22 + pull * 90 + (1 - strike) * 0;
      final cuePath = Path()
        ..moveTo(-retreat, -2.3)
        ..lineTo(-retreat - 260, -5.5)
        ..lineTo(-retreat - 260, 5.5)
        ..lineTo(-retreat, 2.3)
        ..close();
      c.drawShadow(cuePath, AppColors.bg, 4, false);
      c.drawPath(
        cuePath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.gold,
              AppColors.textPrimary,
              AppColors.gold,
              AppColors.warning,
            ],
          ).createShader(Rect.fromLTWH(-retreat - 260, -6, 260, 12)),
      );
      c.drawRect(
        Rect.fromLTWH(-retreat - 260, -5.5, 105, 11),
        Paint()..color = AppColors.bgElevated,
      );
      for (var x = 0.0; x < 95; x += 6) {
        c.drawLine(
          Offset(-retreat - 255 + x, -5),
          Offset(-retreat - 252 + x, 5),
          Paint()
            ..color = AppColors.textTertiary
            ..strokeWidth = 1,
        );
      }
      c.drawRect(
        Rect.fromLTWH(-retreat - 3, -2.4, 3, 4.8),
        Paint()..color = AppColors.accent,
      );
      c.restore();
    }
    if (table.calledPocket != null) {
      final p = PoolTable.pockets[table.calledPocket!];
      c.drawCircle(
        p,
        40,
        Paint()
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    for (final b in table.balls) {
      if (b.pocketed && b.fall >= 1) continue;
      final radius = PoolTable.radius * (b.pocketed ? 1 - b.fall : 1);
      final p = b.pocketed
          ? Offset.lerp(
              b.position,
              PoolTable.pockets.reduce(
                (a, p) => (a - b.position).distance < (p - b.position).distance
                    ? a
                    : p,
              ),
              b.fall,
            )!
          : b.position;
      drawBall(c, p, radius, b.number, b.roll);
    }
    // Transparent return tube below the cloth, outside the aiming area.
    final pipe = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 519, 976, 28),
      const Radius.circular(14),
    );
    c.drawRRect(pipe, Paint()..color = AppColors.bg);
    c.drawRRect(
      pipe,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.textTertiary,
    );
    final returned =
        table.balls.where((b) => b.number != 0 && b.pocketed).toList()..sort(
          (a, b) =>
              (a.returnOrder ?? a.number).compareTo(b.returnOrder ?? b.number),
        );
    for (var i = 0; i < returned.length; i++) {
      final b = returned[i];
      if (b.fall < 1) continue;
      final x =
          28 +
          (958 - i * 25 - 28) * Curves.easeOutCubic.transform(b.returnProgress);
      drawBall(c, Offset(x, 533), 10, b.number, b.returnProgress * 24);
    }
    c.drawLine(
      const Offset(27, 522),
      const Offset(973, 522),
      Paint()
        ..color = AppColors.textPrimary.withValues(alpha: .35)
        ..strokeWidth = 2,
    );
    if (table.placing) {
      c.drawCircle(
        table.cue.position,
        23,
        Paint()
          ..color = AppColors.accent.withValues(alpha: .6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    c.restore();
  }

  static void drawBall(Canvas c, Offset p, double r, int number, double roll) {
    if (r <= 0) return;
    final color = number == 0
        ? AppColors.textPrimary
        : number == 8
        ? AppColors.bgElevated
        : colors[(number - 1) % 7];
    final rect = Rect.fromCircle(center: p, radius: r);
    c.drawOval(
      Rect.fromCenter(
        center: p + Offset(r * .18, r * .28),
        width: r * 2.15,
        height: r * 1.8,
      ),
      Paint()
        ..color = AppColors.bg.withValues(alpha: .6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    c.drawCircle(
      p,
      r,
      Paint()..color = number > 8 ? AppColors.textPrimary : color,
    );
    if (number > 8) {
      c.save();
      c.clipPath(Path()..addOval(rect));
      c.translate(p.dx, p.dy);
      c.rotate(roll * .16);
      c.drawRect(
        Rect.fromLTWH(-r, -r * .58, r * 2, r * 1.16),
        Paint()..color = color,
      );
      c.restore();
    }
    c.drawCircle(
      p,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          radius: 1.1,
          colors: [
            AppColors.textPrimary.withValues(alpha: .27),
            AppColors.bg.withValues(alpha: 0),
            AppColors.bg.withValues(alpha: .72),
          ],
          stops: const [0, .5, 1],
        ).createShader(rect),
    );
    if (number != 0) {
      final label =
          p + Offset(math.sin(roll) * r * .12, math.cos(roll) * r * .12);
      c.drawCircle(label, r * .49, Paint()..color = AppColors.textPrimary);
      final text = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            fontFamily: kFontFamily,
            fontFamilyFallback: kFontFallback,
            fontSize: r * .68,
            fontWeight: FontWeight.w800,
            color: AppColors.bg,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(c, label - Offset(text.width / 2, text.height / 2));
    }
    c.drawOval(
      Rect.fromCenter(
        center: p - Offset(r * .32, r * .43),
        width: r * .45,
        height: r * .23,
      ),
      Paint()..color = AppColors.textPrimary.withValues(alpha: .75),
    );
  }

  @override
  bool shouldRepaint(covariant PoolActionPainter oldDelegate) => true;
}
