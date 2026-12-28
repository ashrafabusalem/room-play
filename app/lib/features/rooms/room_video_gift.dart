import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/game_motion.dart';

/// Gifts filmed as real footage: a transparent clip instead of drawn poses.
///
/// Each one needs four files in `assets/gifts/`, named after the key the
/// server sends: `<key>.webp` (the clip), `<key>_still.webp` (its best frame,
/// for people who turned motion off), `<key>_icon.webp` and `<key>.m4a` (its
/// sound, as long as [duration]).
enum VideoGift {
  tiger(glow: Color(0xFF7FC8FF), climax: .60, rise: .19),
  panther(glow: Color(0xFFB07CFF), climax: .74, rise: .26),
  eagle(glow: Color(0xFFFFC247), climax: .58, flies: true),
  lion(glow: Color(0xFFFFB347), climax: .60, rise: .20),
  dragon(
    glow: Color(0xFFFF6A1F),
    climax: .50,
    flies: true,
    burns: true,
    duration: Duration(milliseconds: 5200),
  );

  const VideoGift({
    required this.glow,
    required this.climax,
    this.rise = 0,
    this.flies = false,
    this.burns = false,
    this.duration = const Duration(milliseconds: 4600),
  });

  final Color glow;

  /// When the big moment (the roar) starts, as a part of the clip.
  final double climax;

  /// How far above their last place the feet start, as a part of the height.
  final double rise;

  /// In the air: fills the width, wings running off both sides, with no floor.
  final bool flies;

  /// Comes closer while the fire in its clip grows until it fills the screen.
  final bool burns;

  final Duration duration;

  /// The most a slow phone may add so that it still shows the ending.
  static const slack = Duration(seconds: 5);

  static VideoGift? parse(String? key) =>
      values.where((gift) => gift.name == key).firstOrNull;

  String get clip => 'assets/gifts/$name.webp';
  String get still => 'assets/gifts/${name}_still.webp';
  String get icon => 'assets/gifts/${name}_icon.webp';

  /// Without `assets/`, which the audio player adds itself.
  String get sound => 'gifts/$name.m4a';
}

class VideoGiftIcon extends StatelessWidget {
  const VideoGiftIcon({super.key, required this.gift});

  final VideoGift gift;

  @override
  Widget build(BuildContext context) =>
      Image.asset(gift.icon, fit: BoxFit.contain, excludeFromSemantics: true);
}

class VideoGiftEffect extends StatefulWidget {
  const VideoGiftEffect({
    super.key,
    required this.gift,
    required this.progress,
    this.onWaiting,
  });

  final VideoGift gift;
  final double progress;

  /// True when the clip has fallen well behind [progress], false once it has
  /// caught up. Holding the progress meanwhile keeps the ending on screen.
  final ValueChanged<bool>? onWaiting;

  @override
  State<VideoGiftEffect> createState() => VideoGiftEffectState();
}

class VideoGiftEffectState extends State<VideoGiftEffect> {
  ui.Codec? _codec;
  ui.Image? _image;
  int _shown = -1;
  int _frames = 1;
  bool _busy = false;
  bool? _still;
  bool _waiting = false;
  final _waited = Stopwatch();

  /// After waiting this long in all, a phone skips to the best frame.
  @visibleForTesting
  static Duration patience = const Duration(milliseconds: 2500);

  @visibleForTesting
  int get shownFrame => _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still != null) return;
    _still = gameMotionDuration(context, 1) == Duration.zero;
    unawaited(_open());
  }

  @override
  void didUpdateWidget(VideoGiftEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_catchUp());
  }

  void _setWaiting(bool value) {
    if (_waiting == value) return;
    _waiting = value;
    value ? _waited.start() : _waited.stop();
    widget.onWaiting?.call(value);
  }

  int get _due =>
      _still! ? 0 : (widget.progress * _frames).floor().clamp(0, _frames - 1);

  Future<void> _open() async {
    try {
      final data = await rootBundle.load(
        _still! ? widget.gift.still : widget.gift.clip,
      );
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      if (!mounted) {
        codec.dispose();
        return;
      }
      _codec = codec;
      _frames = codec.frameCount;
      await _catchUp();
    } catch (_) {
      // A phone short on memory still gets the banner and the glow.
    }
  }

  /// Frames only decode in order, so step up to the one due now. Only the
  /// newest is kept: a whole clip in memory would be over 150 MB.
  Future<void> _catchUp() async {
    final codec = _codec;
    if (codec == null) return;
    if (_due - _shown > 8) _setWaiting(true);
    if (_busy) return;
    _busy = true;
    try {
      while (mounted) {
        if (_shown >= _due) break;
        if (_waiting && _waited.elapsed >= patience) {
          await _skipToEnding();
          break;
        }
        final frame = await codec.getNextFrame();
        if (!mounted) {
          frame.image.dispose();
          break;
        }
        _shown++;
        final old = _image;
        setState(() => _image = frame.image);
        old?.dispose();
      }
    } catch (_) {
      _codec?.dispose();
      _codec = null;
    } finally {
      _busy = false;
      if (mounted) {
        _setWaiting(false);
      } else {
        _release();
      }
    }
  }

  Future<void> _skipToEnding() async {
    _codec?.dispose();
    _codec = null;
    final data = await rootBundle.load(widget.gift.still);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    if (!mounted) {
      image.dispose();
      return;
    }
    final old = _image;
    setState(() {
      _image = image;
      _shown = _frames - 1;
    });
    old?.dispose();
  }

  void _release() {
    _codec?.dispose();
    _codec = null;
    _image?.dispose();
    _image = null;
  }

  @override
  void dispose() {
    // A frame still being decoded releases everything when it returns.
    if (!_busy) _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _VideoGiftPainter(
        _image,
        widget.gift,
        widget.progress,
        (_shown + 1) / _frames,
        _still ?? false,
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _VideoGiftPainter extends CustomPainter {
  const _VideoGiftPainter(
    this.image,
    this.gift,
    this.t,
    this.played,
    this.still,
  );

  final ui.Image? image;
  final VideoGift gift;
  final double t;

  /// How much of the clip is on screen; a slow phone may trail [t].
  final double played;
  final bool still;

  double _ease(double start, double end, [double? at]) {
    final p = (((at ?? t) - start) / (end - start)).clamp(0.0, 1.0);
    return p * p * (3 - 2 * p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final arrive = still ? 1.0 : _ease(0, .12);
    final climax = still ? 1.0 : _ease(gift.climax, gift.climax + .09, played);
    final all = Offset.zero & size;
    canvas.save();
    canvas.clipRect(all);
    canvas.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, .05),
          radius: 1.05,
          colors: [
            Color.lerp(
              Colors.black,
              gift.glow,
              .30 + .22 * climax,
            )!.withValues(alpha: .80 * arrive),
            Colors.black.withValues(alpha: .84 * arrive),
          ],
        ).createShader(all),
    );
    final picture = image;
    if (picture != null) {
      // The ground shakes, then settles, when the big moment lands.
      final shake = still
          ? 0.0
          : math.sin(t * 190) *
                size.width *
                .008 *
                climax *
                (1 - _ease(gift.climax + .10, gift.climax + .30, played));
      final close = still ? 0.0 : _ease(.22, .82, math.min(t, played));
      final height = gift.burns
          ? size.width * (1.12 + .42 * close) * picture.height / picture.width
          : gift.flies
          ? size.width * picture.height / picture.width
          : math.min(
              // Low enough to keep the head clear of the name banner.
              size.height * (.66 + .07 * climax),
              size.width *
                  (1.05 + .20 * climax) *
                  picture.height /
                  picture.width,
            );
      final width = height * picture.width / picture.height;
      final ground = gift.burns
          // The head stays in place; the fire runs off the bottom.
          ? size.height * (.25 + .04 * close) + height * .86
          : gift.flies
          ? size.height * .48 + height / 2
          : size.height * (.86 + .03 * climax);
      // Walking closer brings the feet lower in the frame: keep the light there.
      final feet = ground - height * (still ? 0 : gift.rise * (1 - played));
      // A flying gift is lit from behind instead of from the floor. It must not
      // shake sideways either: that would show where the wings are cut.
      final light = gift.flies ? ground - height * .55 : feet - height * .03;
      final side = gift.flies ? 0.0 : shake;
      canvas.save();
      canvas.translate(size.width / 2 + side, light);
      canvas.scale(1, gift.flies ? 1 : .16);
      final pool = Rect.fromCircle(center: Offset.zero, radius: width * .62);
      canvas.drawOval(
        pool,
        Paint()
          ..shader = RadialGradient(
            colors: [
              gift.glow.withValues(alpha: .50 * arrive),
              gift.glow.withValues(alpha: 0),
            ],
          ).createShader(pool),
      );
      canvas.restore();
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        Rect.fromLTWH(
          (size.width - width) / 2 + side,
          ground - height + (gift.flies ? shake : 0),
          width,
          height,
        ),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: arrive),
      );
      if (gift.burns && !still) _fire(canvas, size, picture);
    }
    if (!still) _sparks(canvas, size, arrive, climax);
    canvas.restore();
  }

  /// Fireballs cut from the clip's own flames roll up from the bottom until
  /// they cover everything. Their edges fade out, so no joins can be seen.
  void _fire(Canvas canvas, Size size, ui.Image picture) {
    final fill = _ease(.56, .91, math.min(t, played));
    if (fill == 0) return;
    final front = size.height * (1.05 - 1.45 * fill);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00FF6A14), Color(0xFFFF7A1A), Color(0xFFFFA733)],
              stops: [0, .5, 1],
            ).createShader(
              Rect.fromLTRB(0, front, size.width, front + size.height * .6),
            ),
    );
    final paint = Paint()
      ..shader = ImageShader(
        picture,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
    // The part of the clip that is solid fire.
    final from = Offset(picture.width * .62, picture.height * .84);
    final reach = Size(picture.width * .16, picture.height * .13);
    const rows = 8, columns = 3, sides = 20;
    for (var i = 0; i < rows * columns; i++) {
      final row = i ~/ columns, seed = (i * .618034) % 1;
      final place = Offset(
        size.width * ((i % columns) / 2 + (row.isOdd ? .16 : -.10)),
        size.height * ((row + seed * .7) / (rows - 1) - .10 * t),
      );
      final grown = ((place.dy - front) / (size.height * .20)).clamp(0.0, 1.0);
      if (grown == 0) continue;
      final radius = size.width * (.30 + .30 * grown + .10 * seed);
      final turn = i * 2.4 + (seed - .5) * t * 1.6;
      final solid = Colors.white.withValues(alpha: grown);
      final clear = Colors.white.withValues(alpha: 0);
      final points = <Offset>[place], texture = <Offset>[from];
      final colors = <Color>[solid];
      final order = <int>[];
      for (final (ring, color) in [(.45, solid), (1.0, clear)]) {
        for (var k = 0; k < sides; k++) {
          final angle = k * 2 * math.pi / sides;
          points.add(place + Offset.fromDirection(angle + turn, radius * ring));
          texture.add(
            from +
                Offset(
                  math.cos(angle) * reach.width * ring * (i.isEven ? 1 : -1),
                  math.sin(angle) * reach.height * ring,
                ),
          );
          colors.add(color);
        }
      }
      for (var k = 0; k < sides; k++) {
        final a = 1 + k, b = 1 + (k + 1) % sides;
        order.addAll([0, a, b, a, a + sides, b, b, a + sides, b + sides]);
      }
      final ball = ui.Vertices(
        ui.VertexMode.triangles,
        points,
        textureCoordinates: texture,
        colors: colors,
        indices: order,
      );
      canvas.drawVertices(ball, BlendMode.modulate, paint);
      ball.dispose();
    }
  }

  void _sparks(Canvas canvas, Size size, double arrive, double climax) {
    final paint = Paint();
    for (var i = 0; i < 46; i++) {
      final seed = (i * .618034) % 1;
      final drift = (t * (.5 + seed) + seed * 3.7) % 1;
      paint.color = (i % 3 == 0 ? Colors.white : gift.glow).withValues(
        alpha: math.sin(drift * math.pi) * arrive * (.35 + .45 * climax),
      );
      canvas.drawCircle(
        Offset(
          size.width * ((i * .377) % 1 + .03 * math.sin(drift * 6 + seed * 9)),
          size.height * (.98 - drift * .85),
        ),
        .8 + seed * 2.2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_VideoGiftPainter old) =>
      old.image != image || old.t != t || old.gift != gift;
}
