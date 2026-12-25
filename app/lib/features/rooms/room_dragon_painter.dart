import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Eight-second cinematic: enter, turn toward the viewer, approach, engulf the
/// camera in fire, then fade. Uses the original six-pose detailed artwork.
class RoomDragonPainter extends CustomPainter {
  const RoomDragonPainter(
    this.progress, {
    this.dragon,
    this.fire,
    this.thumbnail = false,
    this.reducedMotion = false,
  });

  final double progress;
  final ui.Image? dragon;
  final ui.Image? fire;
  final bool thumbnail;
  final bool reducedMotion;
  static const durationSeconds = 8;

  static Rect sourceRect(ui.Image atlas, int frame) {
    final width = atlas.width / 3;
    final height = atlas.height / 2;
    return Rect.fromLTWH(
      (frame % 3) * width + .5,
      (frame ~/ 3) * height + .5,
      width - 1,
      height - 1,
    );
  }

  static Rect heroBounds(Size size, double progress, {bool still = false}) {
    final t = progress.clamp(0.0, 1.0);
    // Front-facing from the first beat. Hold back, then strike on the exhale.
    final approach = still
        ? 1.0
        : Curves.easeOutCubic.transform((t / .39).clamp(0.0, 1.0));
    final strike = still
        ? 0.0
        : Curves.easeInOutCubic.transform(((t - .398) / .114).clamp(0.0, 1.0));
    final edge =
        math.min(size.width * 2.14, size.height * .99) *
        (.60 + .4 * approach + .25 * strike);
    final center = Offset(
      size.width * .5,
      size.height * (.45 + .06 * approach + .026 * strike) +
          (still ? 0 : edge * .009 * math.sin(t * 52 - 1.1)),
    );
    return Rect.fromCenter(center: center, width: edge, height: edge);
  }

  static Offset mouthFor(Rect hero, double progress) =>
      _FlightPose(progress).headPoint(hero, 0, -.12);

  static double fireOpacity(double progress) {
    final t = progress.clamp(0.0, 1.0);
    if (t <= .50 || t >= .97) return 0;
    final rise = Curves.easeOut.transform(((t - .50) / .12).clamp(0.0, 1.0));
    final fall = 1 - Curves.easeIn.transform(((t - .80) / .17).clamp(0.0, 1.0));
    return (rise * fall * .97).clamp(0.0, 1.0);
  }

  static Rect fireBounds(
    Size size,
    double progress, {
    double aspectRatio = 2 / 3,
  }) {
    final hero = heroBounds(size, progress);
    final mouth = mouthFor(hero, progress);
    final growth = Curves.easeOutCubic.transform(
      ((progress - .50) / .22).clamp(0.0, 1.0),
    );
    final height =
        math.max(size.height * 1.6, size.width * 1.4 / aspectRatio) *
        (.025 + 1.1 * growth);
    final width = height * aspectRatio;
    return Rect.fromLTWH(
      mouth.dx - width * .5,
      mouth.dy - height * .38,
      width,
      height,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final image = dragon;
    if (thumbnail) {
      if (image != null) {
        final edge = math.min(size.width, size.height);
        canvas.drawImageRect(
          image,
          sourceRect(image, 3),
          Rect.fromCenter(
            center: size.center(Offset.zero),
            width: edge,
            height: edge,
          ),
          Paint()..filterQuality = FilterQuality.medium,
        );
      }
      return;
    }

    final t = reducedMotion ? .44 : progress.clamp(0.0, 1.0);
    final hero = heroBounds(size, t, still: reducedMotion);
    final pose = _FlightPose(t);
    final mouth = pose.headPoint(hero, 0, -.12);
    final charge = reducedMotion
        ? .16
        : Curves.easeOut.transform(((t - .36) / .18).clamp(0.0, 1.0));
    final auraBounds = Rect.fromCircle(
      center: hero.center,
      radius: size.longestSide * .58,
    );
    canvas.drawRect(
      auraBounds,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: .08 + charge * .15),
            AppColors.warning.withValues(alpha: charge * .08),
            Colors.transparent,
          ],
        ).createShader(auraBounds),
    );

    if (image != null) {
      final fade = reducedMotion
          ? 1.0
          : (1 - ((t - .84) / .16).clamp(0.0, 1.0));
      if (reducedMotion) {
        canvas.drawImageRect(
          image,
          sourceRect(image, 3),
          hero,
          Paint()..filterQuality = FilterQuality.medium,
        );
      } else {
        final reveal = Curves.easeOut.transform((t / .16).clamp(0.0, 1.0));
        _fly(canvas, image, hero, t, fade * reveal, pose);
        for (final side in [-1, 1]) {
          final eye = pose.headPoint(hero, side * .039, -.212);
          final glint = Rect.fromCircle(center: eye, radius: hero.width * .023);
          canvas.drawOval(
            glint,
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = RadialGradient(
                colors: [
                  AppColors.gold.withValues(alpha: fade * .78),
                  Colors.transparent,
                ],
              ).createShader(glint),
          );
        }
      }
      // A gradual throat glow previews the incoming burst without flashing.
      if (t > .36 && t < .63 && !reducedMotion) {
        final glow = Rect.fromCircle(
          center: mouth,
          radius: hero.width * (.015 + charge * .035),
        );
        canvas.drawOval(
          glow,
          Paint()
            ..shader = RadialGradient(
              colors: [
                AppColors.gold.withValues(alpha: charge * .9),
                AppColors.warning.withValues(alpha: charge * .55),
                Colors.transparent,
              ],
            ).createShader(glow),
        );
      }
    }

    if (!reducedMotion) {
      final opacity = fireOpacity(t);
      final flame = fire;
      if (image != null && flame != null && opacity > 0) {
        final target = fireBounds(
          size,
          t,
          aspectRatio: flame.width / flame.height,
        );
        canvas.save();
        canvas.translate(mouth.dx, mouth.dy);
        canvas.rotate(math.sin(t * math.pi * 3) * .015);
        canvas.translate(-mouth.dx, -mouth.dy);
        canvas.drawImageRect(
          flame,
          Rect.fromLTWH(0, 0, flame.width.toDouble(), flame.height.toDouble()),
          target,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: opacity),
        );
        canvas.restore();
      }
      // Embers travel outward after the blast and upward during the approach.
      for (var i = 0; i < 40; i++) {
        final travel = (t * 1.4 + i * .6180339) % 1;
        final blast = ((t - .50) / .35).clamp(0.0, 1.0);
        final angle = i * 2.39996;
        final point = Offset(
          size.width * ((i * .381966) % 1) +
              math.cos(angle) * blast * size.width * travel,
          size.height * (1 - travel) +
              math.sin(angle) * blast * size.height * travel,
        );
        final alpha = math.sin(travel * math.pi) * math.sin(t * math.pi);
        canvas.drawCircle(
          point,
          .8 + i % 3,
          Paint()
            ..color = AppColors.gold.withValues(
              alpha: alpha.clamp(0.0, 1.0) * .75,
            ),
        );
      }
    }
  }

  // Project the original artwork over a shallow articulated surface. The wing
  // tips lag the shoulders and sweep in depth while the face stays registered.
  static double wingBeat(double t, double span) =>
      math.sin(t * 52 - span * 1.15);
  void _fly(
    Canvas canvas,
    ui.Image image,
    Rect hero,
    double t,
    double opacity,
    _FlightPose pose,
  ) {
    const n = 40;
    final pos = Float32List((n + 1) * (n + 1) * 2),
        uv = Float32List((n + 1) * (n + 1) * 2);
    final src = sourceRect(image, 3);
    for (var j = 0; j <= n; j++) {
      final y = j / n;
      final neck = _FlightPose.smooth(.40, .55, y);
      final chest =
          _FlightPose.smooth(.38, .52, y) *
          (1 - _FlightPose.smooth(.54, .77, y));
      final drag = _FlightPose.smooth(.58, .97, y);
      for (var i = 0; i <= n; i++) {
        final x = i / n - .5, s = x.abs();
        final skull = (1 - neck) * (1 - _FlightPose.smooth(.125, .24, s));
        final wing =
            ((s - .125) / .32).clamp(0.0, 1.0) *
            ((.64 - y) / .25).clamp(0.0, 1.0);
        final tail = ((y - .77) / .23).clamp(0.0, 1.0);
        final phase = wingBeat(t, wing);
        final angle = .48 * phase + .19;
        final depth =
            wing * .24 * math.sin(angle) +
            chest * pose.inhale * (1 - _FlightPose.smooth(.05, .19, s));
        final perspective = 1 / (1 - depth);
        final k = (j * (n + 1) + i) * 2;
        final bx =
            (x * (1 - wing * (1 - math.cos(angle))) +
                .045 * tail * math.sin(t * 18 - tail * 2)) *
            perspective;
        final by = (y - .5 + wing * (.087 + .084 * phase)) * perspective;
        final bodyX =
            pose.bodyX * (1 - drag) + bx * pose.bodyCos - by * pose.bodySin;
        final bodyY =
            pose.bodyY +
            bx * pose.bodySin +
            by * pose.bodyCos -
            chest * pose.inhale * .13;
        final hx = pose.skullX(x, y - .5);
        final hy = pose.skullY(x, y - .5);
        pos[k] = hero.center.dx + hero.width * (bodyX + (hx - bodyX) * skull);
        pos[k + 1] =
            hero.center.dy + hero.height * (bodyY + (hy - bodyY) * skull);
        uv[k] = src.left + (x + .5) * src.width;
        uv[k + 1] = src.top + y * src.height;
      }
    }
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      pos,
      textureCoordinates: uv,
      indices: _triangles,
    );
    canvas.drawVertices(
      vertices,
      BlendMode.srcOver,
      Paint()
        ..color = Colors.white.withValues(alpha: opacity)
        ..shader = ui.ImageShader(
          image,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.medium,
        ),
    );
    vertices.dispose();
  }

  static final _triangles = Uint16List.fromList([
    for (var j = 0; j < 40; j++)
      for (var i = 0; i < 40; i++) ...[
        j * 41 + i,
        j * 41 + i + 1,
        j * 41 + i + 41,
        j * 41 + i + 1,
        j * 41 + i + 42,
        j * 41 + i + 41,
      ],
  ]);

  @override
  bool shouldRepaint(covariant RoomDragonPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      dragon != oldDelegate.dragon ||
      fire != oldDelegate.fire ||
      reducedMotion != oldDelegate.reducedMotion ||
      thumbnail != oldDelegate.thumbnail;
}

// The skull rotates as one piece, blending into the neck above the chest.
// The shoulders follow the head by 180 ms and settle before the strike.
class _FlightPose {
  _FlightPose(double t) {
    final seconds = t * RoomDragonPainter.durationSeconds;
    final beat = t * 52;
    final focus = 1 - smooth(.34, .49, t);
    final windup = smooth(.31, .415, t) - smooth(.415, .505, t);
    final recoil = smooth(.46, .51, t) - smooth(.51, .60, t);
    final lead = math.sin(seconds * 2.42 + .45);
    final follow = math.sin((seconds - .18) * 2.42 + .45);
    final roll = focus * (.091 * lead + .018 * math.sin(beat - .5));
    final bank = focus * .046 * follow;
    headCos = math.cos(roll);
    headSin = math.sin(roll);
    bodyCos = math.cos(bank);
    bodySin = math.sin(bank);
    headX = focus * (.024 * lead + .004 * math.sin(beat));
    headY = .011 * math.sin(beat + .34) * focus - .028 * windup + .019 * recoil;
    bodyX = .014 * follow * focus;
    bodyY =
        .008 * math.sin(beat - 1.58) * focus - .010 * windup + .008 * recoil;
    inhale = .026 * (1 + math.sin(seconds * 3.3 - .8)) * focus + .085 * windup;
  }
  late final double headX,
      headY,
      headCos,
      headSin,
      bodyX,
      bodyY,
      bodyCos,
      bodySin,
      inhale;
  static double smooth(double start, double end, double x) {
    final u = ((x - start) / (end - start)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  double skullX(double x, double y) =>
      headX + x * headCos - (y + .20) * headSin;
  double skullY(double x, double y) =>
      headY - .20 + x * headSin + (y + .20) * headCos;
  Offset headPoint(Rect hero, double x, double y) =>
      hero.center + Offset(skullX(x, y), skullY(x, y)) * hero.width;
}
