import 'package:flutter/material.dart';

import 'room_dragon_painter.dart';

/// The original detailed dragon artwork, cached locally for the gift overlay.
class RoomDragonEffect extends StatefulWidget {
  const RoomDragonEffect({
    super.key,
    required this.progress,
    this.thumbnail = false,
  });

  static const portraitPath = 'assets/gifts/dragon_turn_front_3d_v2.png';
  static const firePath = 'assets/gifts/dragon_camera_fire_v1.png';
  static const portrait = AssetImage(portraitPath);
  static const fire = AssetImage(firePath);
  static const duration = Duration(seconds: RoomDragonPainter.durationSeconds);
  final double progress;
  final bool thumbnail;

  static Future<void> warmUp(BuildContext context) async {
    await Future.wait([
      precacheImage(portrait, context),
      precacheImage(fire, context),
    ]);
  }

  @override
  State<RoomDragonEffect> createState() => _RoomDragonEffectState();
}

class _RoomDragonEffectState extends State<RoomDragonEffect> {
  bool _still = false;
  ImageStream? _stream;
  ImageInfo? _image;
  ImageStream? _fireStream;
  ImageInfo? _fireImage;
  late final _fireListener = ImageStreamListener((image, synchronous) {
    if (!mounted) {
      image.dispose();
      return;
    }
    final previous = _fireImage;
    setState(() => _fireImage = image);
    previous?.dispose();
  }, onError: (Object error, StackTrace? stack) {});
  late final _listener = ImageStreamListener(
    _onImage,
    onError: (Object error, StackTrace? stack) {
      // The bundled asset is validated in tests; keep the room interactive if
      // decoding fails on a memory-constrained device.
    },
  );

  void _onImage(ImageInfo image, bool synchronous) {
    if (!mounted) {
      image.dispose();
      return;
    }
    final previous = _image;
    setState(() => _image = image);
    previous?.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);

    _resolveImages();
  }

  void _resolveImages() {
    final stream = RoomDragonEffect.portrait.resolve(
      createLocalImageConfiguration(context),
    );
    if (stream.key != _stream?.key) {
      _stream?.removeListener(_listener);
      _stream = stream..addListener(_listener);
    }
    final fireStream = RoomDragonEffect.fire.resolve(
      createLocalImageConfiguration(context),
    );
    if (fireStream.key != _fireStream?.key) {
      _fireStream?.removeListener(_fireListener);
      _fireStream = fireStream..addListener(_fireListener);
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _image?.dispose();
    _fireStream?.removeListener(_fireListener);
    _fireImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: IgnorePointer(
      child: CustomPaint(
        painter: RoomDragonPainter(
          widget.progress,
          dragon: _image?.image,
          fire: _fireImage?.image,
          thumbnail: widget.thumbnail,
          reducedMotion: _still,
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
