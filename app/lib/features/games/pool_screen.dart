import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../games/pool_table.dart';
import '../../l10n/gen/app_localizations.dart';

class PoolScreen extends StatefulWidget {
  const PoolScreen({super.key});
  @override
  State<PoolScreen> createState() => _PoolScreenState();
}

class _PoolScreenState extends State<PoolScreen>
    with SingleTickerProviderStateMixin {
  final _table = PoolTable();
  late final Ticker _ticker;
  Duration _previous = Duration.zero;
  double _angle = 0, _power = .5;
  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _previous).inMicroseconds / 1000000;
      _previous = elapsed;
      if (_table.moving) setState(() => _table.step(dt));
      if (!_table.moving) _ticker.stop();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _aim(Offset point, Size size) {
    if (_table.moving || _table.finished) return;
    final p = Offset(
      point.dx / size.width * PoolTable.width,
      point.dy / size.height * PoolTable.height,
    );
    setState(() {
      if (_table.scratch) {
        _table.placeCue(p);
      } else {
        _angle = math.atan2(
          p.dy - _table.cue.position.dy,
          p.dx - _table.cue.position.dx,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.poolPractice)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(l.poolInstructions),
              const SizedBox(height: 24),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (d) => _aim(d.localPosition, size),
                          onPanUpdate: (d) => _aim(d.localPosition, size),
                          onTapDown: (d) => _aim(d.localPosition, size),
                          child: CustomPaint(
                            painter: _PoolPainter(_table, _angle),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_table.finished)
                Text(_table.won ? l.poolWon : l.poolLost)
              else if (_table.scratch && !_table.moving)
                Text(l.poolScratch),
              Text(l.poolPower),
              Slider(
                value: _power,
                onChanged: _table.moving
                    ? null
                    : (v) => setState(() => _power = v),
              ),
              Wrap(
                spacing: 12,
                children: [
                  FilledButton(
                    onPressed:
                        _table.moving || _table.finished || _table.scratch
                        ? null
                        : () {
                            setState(() => _table.shoot(_angle, _power));
                            _previous = Duration.zero;
                            _ticker.start();
                          },
                    child: Text(l.poolShoot),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      _ticker.stop();
                      setState(() {
                        _table.reset();
                        _angle = 0;
                      });
                    },
                    child: Text(l.poolReset),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PoolPainter extends CustomPainter {
  _PoolPainter(this.table, this.angle);
  final PoolTable table;
  final double angle;
  static const _colors = [
    AppColors.gold,
    AppColors.accent,
    AppColors.danger,
    AppColors.primary,
    AppColors.warning,
    AppColors.success,
    AppColors.levelPink,
  ];
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / PoolTable.width, size.height / PoolTable.height);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1000, 500),
      Paint()..color = AppColors.micActive,
    );
    for (final p in PoolTable.pockets) {
      canvas.drawCircle(p, 26, Paint()..color = AppColors.bg);
    }
    if (!table.moving && !table.scratch && !table.finished) {
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        table.cue.position,
        table.cue.position + direction * 190,
        Paint()
          ..color = AppColors.textSecondary
          ..strokeWidth = 2,
      );
      canvas.drawLine(
        table.cue.position - direction * 24,
        table.cue.position - direction * 145,
        Paint()
          ..color = AppColors.gold
          ..strokeWidth = 5,
      );
    }
    for (final ball in table.balls.where((b) => !b.pocketed)) {
      final color = ball.number == 0
          ? AppColors.textPrimary
          : ball.number == 8
          ? AppColors.bg
          : _colors[(ball.number - 1) % 7];
      canvas.drawCircle(
        ball.position + const Offset(2, 3),
        PoolTable.radius,
        Paint()..color = AppColors.surfaceHigh,
      );
      canvas.drawCircle(
        ball.position,
        PoolTable.radius,
        Paint()..color = color,
      );
      if (ball.number > 8) {
        canvas.drawArc(
          Rect.fromCircle(center: ball.position, radius: PoolTable.radius - 2),
          -.5,
          1,
          false,
          Paint()
            ..color = AppColors.textPrimary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      }
      if (ball.number != 0) {
        canvas.drawCircle(
          ball.position,
          7,
          Paint()..color = AppColors.textPrimary,
        );
        final text = TextPainter(
          text: TextSpan(
            text: '${ball.number}',
            style: const TextStyle(
              fontFamily: kFontFamily,
              fontFamilyFallback: kFontFallback,
              color: AppColors.bg,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(
          canvas,
          ball.position - Offset(text.width / 2, text.height / 2),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PoolPainter oldDelegate) => true;
}
