import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/game_motion.dart';

/// Gifts filmed as real footage: a transparent clip instead of drawn poses.
///
/// Each one needs three files in `assets/gifts/`, named after the key the
/// server sends: `<key>.webp` (the clip), `<key>_still.webp` (its best frame,
/// for people who turned motion off) and `<key>_icon.webp`.
enum VideoGift {
  tiger(glow: Color(0xFF7FC8FF), climax: .60);

  const VideoGift({required this.glow, required this.climax});

  final Color glow;

  /// When the big moment (the roar) starts, as a part of the clip.
  final double climax;

  static const duration = Duration(milliseconds: 4600);

  static VideoGift? parse(String? key) =>
      values.where((gift) => gift.name == key).firstOrNull;

  String get clip => 'assets/gifts/$name.webp';
  String get still => 'assets/gifts/${name}_still.webp';
  String get icon => 'assets/gifts/${name}_icon.webp';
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
  });

  final VideoGift gift;
  final double progress;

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
    if (codec == null || _busy) return;
    _busy = true;
    try {
      while (mounted) {
        final due = _still!
            ? 0
            : (widget.progress * codec.frameCount).floor().clamp(
                0,
                codec.frameCount - 1,
              );
        if (_shown >= due) break;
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
      _codec = null;
      codec.dispose();
    } finally {
      _busy = false;
      if (!mounted) _release();
    }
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
      final height = math.min(
        size.height * (.70 + .12 * climax),
        size.width * (1.05 + .20 * climax) * picture.height / picture.width,
      );
      final width = height * picture.width / picture.height;
      final ground = size.height * (.86 + .03 * climax);
      // Walking closer brings the feet lower in the frame: keep the light there.
      final feet = ground - height * (still ? 0 : .19 * (1 - played));
      canvas.save();
      canvas.translate(size.width / 2 + shake, feet - height * .03);
      canvas.scale(1, .16);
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
          (size.width - width) / 2 + shake,
          ground - height,
          width,
          height,
        ),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: arrive),
      );
    }
    if (!still) _sparks(canvas, size, arrive, climax);
    canvas.restore();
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
