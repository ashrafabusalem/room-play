import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../games/ludo_game.dart';

/// Geometry stays LTR internally; the screen mirrors the whole board for RTL.
class LudoPainter extends CustomPainter {
  LudoPainter({
    required this.game,
    this.movingPlayer,
    this.movingToken,
    this.movingProgress,
    this.highlight = true,
  });
  final LudoGame game;
  final int? movingPlayer, movingToken;
  final double? movingProgress;
  final bool highlight;
  static const colors = [
    AppColors.danger,
    AppColors.success,
    AppColors.gold,
    AppColors.accent,
  ];

  static const route = <Offset>[
    Offset(1, 6),
    Offset(2, 6),
    Offset(3, 6),
    Offset(4, 6),
    Offset(5, 6),
    Offset(6, 5),
    Offset(6, 4),
    Offset(6, 3),
    Offset(6, 2),
    Offset(6, 1),
    Offset(6, 0),
    Offset(7, 0),
    Offset(8, 0),
    Offset(8, 1),
    Offset(8, 2),
    Offset(8, 3),
    Offset(8, 4),
    Offset(8, 5),
    Offset(9, 6),
    Offset(10, 6),
    Offset(11, 6),
    Offset(12, 6),
    Offset(13, 6),
    Offset(14, 6),
    Offset(14, 7),
    Offset(14, 8),
    Offset(13, 8),
    Offset(12, 8),
    Offset(11, 8),
    Offset(10, 8),
    Offset(9, 8),
    Offset(8, 9),
    Offset(8, 10),
    Offset(8, 11),
    Offset(8, 12),
    Offset(8, 13),
    Offset(8, 14),
    Offset(7, 14),
    Offset(6, 14),
    Offset(6, 13),
    Offset(6, 12),
    Offset(6, 11),
    Offset(6, 10),
    Offset(6, 9),
    Offset(5, 8),
    Offset(4, 8),
    Offset(3, 8),
    Offset(2, 8),
    Offset(1, 8),
    Offset(0, 8),
    Offset(0, 7),
    Offset(0, 6),
  ];

  static Offset rotate(Offset point, int player) {
    for (var i = 0; i < player; i++) {
      point = Offset(14 - point.dy, point.dx);
    }
    return point;
  }

  static Offset position(int player, int token, int progress) {
    if (progress < 0) {
      return rotate(
        Offset(1.7 + (token % 2) * 2.6, 1.7 + (token ~/ 2) * 2.6),
        player,
      );
    }
    if (progress <= 50) return route[LudoGame.globalSquare(player, progress)];
    if (progress <= 56) {
      return rotate(Offset((progress - 50).toDouble(), 7), player);
    }
    return rotate(
      Offset(6.65 + (token % 2) * .28, 6.65 + (token ~/ 2) * .28),
      player,
    );
  }

  static Offset tokenPosition(LudoGame game, int p, int t) {
    final progress = game.tokens[p][t];
    final base = position(p, t, progress);
    if (progress < 0 || progress == 57) return base;
    final occupants = <(int, int)>[];
    for (var player = 0; player < game.players; player++) {
      for (var token = 0; token < 4; token++) {
        if (game.tokens[player][token] >= 0 &&
            position(player, token, game.tokens[player][token]) == base) {
          occupants.add((player, token));
        }
      }
    }
    if (occupants.length < 2) return base;
    final angle = occupants.indexOf((p, t)) * math.pi * 2 / occupants.length;
    return base + Offset(math.cos(angle), math.sin(angle)) * .24;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 15;
    canvas.save();
    canvas.scale(unit);
    final paint = Paint();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 15, 15),
        const Radius.circular(.45),
      ),
      paint..color = AppColors.surfaceHigh,
    );
    for (var p = 0; p < 4; p++) {
      canvas.save();
      canvas.translate(7.5, 7.5);
      canvas.rotate(p * math.pi / 2);
      canvas.translate(-7.5, -7.5);
      final color = colors[p];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(.2, .2, 5.6, 5.6),
          const Radius.circular(.55),
        ),
        paint..color = color.withValues(alpha: .85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(.9, .9, 4.2, 4.2),
          const Radius.circular(.65),
        ),
        paint..color = AppColors.bgElevated,
      );
      for (var t = 0; t < 4; t++) {
        canvas.drawCircle(
          Offset(2.2 + (t % 2) * 2.6, 2.2 + (t ~/ 2) * 2.6),
          .48,
          paint..color = color.withValues(alpha: .2),
        );
      }
      for (var step = 1; step <= 6; step++) {
        _cell(
          canvas,
          paint,
          Offset(step.toDouble(), 7),
          color.withValues(alpha: .75),
        );
      }
      final triangle = Path()
        ..moveTo(6.5, 6.5)
        ..lineTo(7.5, 7.5)
        ..lineTo(6.5, 8.5)
        ..close();
      canvas.drawPath(triangle, paint..color = color);
      canvas.restore();
    }
    for (var i = 0; i < route.length; i++) {
      final start = LudoGame.offsets.indexOf(i);
      _cell(
        canvas,
        paint,
        route[i],
        start >= 0
            ? colors[start]
            : AppColors.textPrimary.withValues(alpha: .93),
      );
      if (LudoGame.safeSquares.contains(i)) {
        final center = route[i] + const Offset(.5, .5);
        final star = Path();
        for (var v = 0; v < 10; v++) {
          final a = v * math.pi / 5 - math.pi / 2;
          final r = v.isEven ? .29 : .13;
          final point = center + Offset(math.cos(a), math.sin(a)) * r;
          if (v == 0) {
            star.moveTo(point.dx, point.dy);
          } else {
            star.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(
          star..close(),
          paint..color = AppColors.bgElevated.withValues(alpha: .45),
        );
      }
    }
    for (var p = 0; p < game.players; p++) {
      for (var t = 0; t < 4; t++) {
        var pos = tokenPosition(game, p, t);
        if (p == movingPlayer && t == movingToken && movingProgress != null) {
          final from = movingProgress!.floor();
          pos = Offset.lerp(
            position(p, t, from),
            position(p, t, movingProgress!.ceil()),
            movingProgress! - from,
          )!;
        }
        final center = pos + const Offset(.5, .5);
        final active = highlight && p == game.turn && game.legal.contains(t);
        if (active) {
          canvas.drawCircle(
            center,
            .55,
            paint..color = colors[p].withValues(alpha: .3),
          );
          canvas.drawCircle(
            center,
            .49,
            paint
              ..color = AppColors.textPrimary
              ..style = PaintingStyle.stroke
              ..strokeWidth = .07,
          );
          paint.style = PaintingStyle.fill;
        }
        canvas.drawCircle(
          center + const Offset(0, .08),
          .34,
          paint..color = AppColors.bg.withValues(alpha: .4),
        );
        canvas.drawCircle(center, .34, paint..color = colors[p]);
        canvas.drawCircle(
          center,
          .23,
          paint..color = Color.lerp(colors[p], AppColors.textPrimary, .28)!,
        );
        canvas.drawCircle(
          center + const Offset(-.08, -.1),
          .075,
          paint..color = AppColors.textPrimary.withValues(alpha: .7),
        );
      }
    }
    canvas.restore();
  }

  void _cell(Canvas canvas, Paint paint, Offset pos, Color color) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(pos.dx + .04, pos.dy + .04, .92, .92),
          const Radius.circular(.09),
        ),
        paint..color = color,
      );

  @override
  bool shouldRepaint(covariant LudoPainter oldDelegate) => true;
}
