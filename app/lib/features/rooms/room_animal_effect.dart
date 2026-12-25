import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/game_motion.dart';

enum AnimalGift {
  lion,
  whale,
  monkey;

  static AnimalGift? parse(String? key) => switch (key) {
    'lion' => lion,
    'whale' => whale,
    'monkey' => monkey,
    _ => null,
  };
  // Normalized to the source art board. The raised banana extends into
  // the empty space below the middle whale.
  Rect cell(int pose) {
    final bounds = switch (this) {
      lion => [(1, 0, 412, 413), (422, 0, 827, 413), (839, 0, 1254, 413)],
      whale => [
        (0, 420, 400, 819),
        (410, 429, 836, 760),
        (842, 420, 1254, 787),
      ],
      monkey => [
        (0, 839, 402, 1254),
        (421, 774, 826, 1254),
        (838, 830, 1254, 1254),
      ],
    };
    final (l, t, r, b) = bounds[pose];
    return Rect.fromLTRB(l / 1254, t / 1254, r / 1254, b / 1254);
  }
}

class AnimalEffect extends StatefulWidget {
  const AnimalEffect({
    super.key,
    required this.animal,
    required this.progress,
    this.thumbnail = false,
  });
  final AnimalGift animal;
  final double progress;
  final bool thumbnail;
  static const artwork = AssetImage('assets/gifts/wildlife.png');
  @override
  State<AnimalEffect> createState() => _AnimalEffectState();
}

class _AnimalEffectState extends State<AnimalEffect> {
  ImageStream? stream;
  ImageInfo? info;
  late final listener = ImageStreamListener((frame, _) {
    final old = info;
    setState(() => info = frame);
    old?.dispose();
  });
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AnimalEffect.artwork.resolve(
      createLocalImageConfiguration(context),
    );
    if (next.key != stream?.key) {
      stream?.removeListener(listener);
      stream = next..addListener(listener);
    }
  }

  @override
  void dispose() {
    stream?.removeListener(listener);
    info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = info?.image;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: image == null
              ? null
              : AnimalPainter(
                  image,
                  widget.animal,
                  widget.progress,
                  widget.thumbnail,
                  gameMotionDuration(context, 1) == Duration.zero,
                ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class AnimalPainter extends CustomPainter {
  const AnimalPainter(this.atlas, this.animal, this.t, this.thumb, this.still);
  final ui.Image atlas;
  final AnimalGift animal;
  final double t;
  final bool thumb, still;
  double ease(double start, double end) {
    final p = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return p * p * (3 - 2 * p);
  }

  void drawPose(
    Canvas c,
    int index,
    Offset center,
    double extent,
    double angle,
    double opacity,
  ) {
    if (opacity <= 0) return;
    final cell = animal.cell(index);
    final src = Rect.fromLTRB(
      cell.left * atlas.width,
      cell.top * atlas.height,
      cell.right * atlas.width,
      cell.bottom * atlas.height,
    );
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: extent * src.width / src.longestSide,
      height: extent * src.height / src.longestSide,
    );
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    c.drawImageRect(
      atlas,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0)),
    );
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    final w = s.width, h = s.height, d = s.shortestSide;
    final lion = animal == AnimalGift.lion, whale = animal == AnimalGift.whale;
    final color = lion
        ? AppColors.gold
        : whale
        ? AppColors.accent
        : AppColors.success;
    if (thumb || still) {
      drawPose(
        c,
        lion ? 2 : 1,
        Offset(w * .5, h * (thumb ? .5 : .44)),
        d * (thumb ? 1 : .85),
        0,
        1,
      );
      return;
    }
    c.save();
    c.clipRect(Offset.zero & s);
    final sky = Rect.fromCenter(
      center: Offset(w * .5, h * .45),
      width: w * 2,
      height: h * 1.55,
    );
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: .54),
            Colors.black.withValues(alpha: .55),
            Colors.transparent,
          ],
        ).createShader(sky),
    );
    final u = ((t - .05) / .74).clamp(0.0, 1.0);
    final jump = 4 * u * (1 - u);
    final entry = Curves.easeOutCubic.transform((t / .25).clamp(0.0, 1.0));
    late Offset center;
    late double turn, scale, a, b;
    if (lion) {
      final roar = ease(.32, .43);
      center = Offset(
        w * (.5 + .007 * math.sin(132 * t) * roar * (1 - ease(.44, .61))),
        h * (.54 - .09 * entry + .018 * roar),
      );
      turn = -.07 * (1 - entry);
      scale = .55 + .38 * entry + .18 * roar;
      a = ease(.235, .30);
      b = ease(.34, .39);
      for (int i = 0; i < 3; i++) {
        final p = ((t - .36 - .075 * i) / .31).clamp(0.0, 1.0);
        c.drawCircle(
          center,
          d * (.25 + p * .88),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8 * (1 - p)
            ..color = color.withValues(alpha: .62 * math.sin(p * math.pi)),
        );
      }
    } else if (whale) {
      center = Offset(w * (.16 + .68 * u), h * (.85 - .49 * jump));
      scale = .69 + .24 * jump;
      // Match the angle of travel across the three breach poses.
      a = t < .33 ? 0 : 1;
      b = t < .54 ? 0 : 1;
      turn =
          math.atan2(2.45 * (2 * u - 1), 1) +
          .78 * (1 - a) +
          .24 * (a - b) -
          .78 * b;
    } else {
      final bounce = ((t - .62) / .20).clamp(0.0, 1.0);
      final hop = ((t - .14) / .48).clamp(0.0, 1.0);
      center = Offset(
        w * (.38 + .22 * hop - .09 * bounce),
        h * (.58 - .29 * 4 * hop * (1 - hop) - .06 * 4 * bounce * (1 - bounce)),
      );
      scale = .65 + .13 * math.sin(hop * math.pi) + .08 * bounce;
      turn = -.17 * math.sin(t * 14);
      a = ease(.14, .19);
      b = ease(.57, .63);
    }
    final aura = Rect.fromCircle(center: center, radius: d * .69);
    c.drawOval(
      aura,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: .86), Colors.transparent],
        ).createShader(aura),
    );
    final fade = ease(0, .11);
    drawPose(c, 0, center, d * scale, turn, fade * (1 - a));
    drawPose(c, 1, center, d * scale, turn, fade * (a - b));
    drawPose(c, 2, center, d * scale, turn, fade * b);
    if (whale) {
      for (int layer = 0; layer < 3; layer++) {
        final wave = Path()..moveTo(0, h);
        for (int i = 0; i <= 72; i++) {
          final x = i / 72;
          wave.lineTo(
            x * w,
            h *
                (.73 +
                    .028 * layer +
                    .017 * math.sin(13 * x + layer * 2 + t * 21) +
                    .008 * math.cos(24 * x - t * 12)),
          );
        }
        wave.lineTo(w, h);
        wave.close();
        c.drawPath(
          wave,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.cyanAccent.withValues(alpha: .67),
                AppColors.accent.withValues(alpha: .58),
                Colors.transparent,
              ],
              stops: const [0, .12, 1],
            ).createShader(wave.getBounds()),
        );
      }
    }
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 68; i++) {
      final seed = (i * .618034) % 1;
      final phase = whale
          ? (t - (i.isEven ? .052 : .65) - seed * .09) / .34
          : (t - (lion ? .34 : .16) - seed * .17) / .57;
      if (phase <= 0 || phase >= 1) continue;
      final angle = i * 2.4 + math.sin(i * 3.73) * 2.1;
      final alpha = math.sin(phase * math.pi);
      paint.color = (i % 3 == 0 ? Colors.white : color).withValues(
        alpha: alpha,
      );
      if (whale) {
        final pos = Offset(
          w * ((i.isEven ? .16 : .84) + math.cos(angle) * phase * .59),
          h * (.75 - phase * (1.1 + seed * .43) + phase * phase * 1.65),
        );
        c.drawCircle(pos, 1 + seed * 4, paint);
      } else if (lion) {
        final pos =
            center +
            Offset.fromDirection(angle, d * (.21 + phase * (.45 + seed)));
        c.drawLine(
          pos,
          pos + Offset.fromDirection(angle, 3 + seed * 17),
          paint..strokeWidth = 1 + seed * 2,
        );
      } else {
        final pos = Offset(
          w * (.5 + math.cos(angle) * phase * .85),
          h * (.46 - phase * (.8 + seed) + phase * phase * 1.8),
        );
        c.save();
        c.translate(pos.dx, pos.dy);
        c.rotate(angle + t * 14);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 5, height: 13),
          paint
            ..color = (i.isEven ? AppColors.gold : color).withValues(
              alpha: alpha,
            ),
        );
        c.restore();
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(AnimalPainter old) =>
      old.atlas != atlas ||
      old.animal != animal ||
      old.still != still ||
      old.thumb != thumb ||
      (!still && !thumb && old.t != t);
}
