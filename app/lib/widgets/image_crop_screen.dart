import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_palette.dart';
import '../l10n/gen/app_localizations.dart';

/// Crops on-device before upload; no source image is sent until Save is tapped.
Future<Uint8List?> cropImage(
  BuildContext context,
  Uint8List bytes, {
  required double aspectRatio,
}) => Navigator.of(context).push<Uint8List>(
  MaterialPageRoute(
    builder: (_) => ImageCropScreen(bytes: bytes, aspectRatio: aspectRatio),
  ),
);

class ImageCropScreen extends StatefulWidget {
  const ImageCropScreen({
    super.key,
    required this.bytes,
    required this.aspectRatio,
  });

  final Uint8List bytes;
  final double aspectRatio;

  @override
  State<ImageCropScreen> createState() => _ImageCropScreenState();
}

class _ImageCropScreenState extends State<ImageCropScreen> {
  ui.Image? _image;
  double _zoom = 1;
  double _startZoom = 1;
  double _centerX = 0;
  double _centerY = 0;
  Size _previewSize = Size.zero;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromList(widget.bytes, (image) {
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _image = image;
        _centerX = image.width / 2;
        _centerY = image.height / 2;
      });
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Rect get _sourceRect {
    final image = _image!;
    final imageRatio = image.width / image.height;
    final baseWidth = imageRatio > widget.aspectRatio
        ? image.height * widget.aspectRatio
        : image.width.toDouble();
    final width = baseWidth / _zoom;
    final height = width / widget.aspectRatio;
    final x = _centerX.clamp(width / 2, image.width - width / 2);
    final y = _centerY.clamp(height / 2, image.height - height / 2);
    return Rect.fromCenter(center: Offset(x, y), width: width, height: height);
  }

  Future<void> _save() async {
    if (_saving || _image == null) return;
    setState(() => _saving = true);
    try {
      final width = widget.aspectRatio == 1 ? 1024 : 1600;
      final height = (width / widget.aspectRatio).round();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        _image!,
        _sourceRect,
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final output = await recorder.endRecording().toImage(width, height);
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      output.dispose();
      if (mounted && data != null) {
        Navigator.of(context).pop(data.buffer.asUint8List());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.photoCropTitle)),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _previewSize = constraints.biggest;
                    return GestureDetector(
                      onScaleStart: (_) => _startZoom = _zoom,
                      onScaleUpdate: (details) {
                        if (_image == null || _previewSize.isEmpty) return;
                        final previous = _sourceRect;
                        setState(() {
                          _zoom = (_startZoom * details.scale).clamp(1.0, 4.0);
                          _centerX -=
                              details.focalPointDelta.dx *
                              previous.width /
                              _previewSize.width;
                          _centerY -=
                              details.focalPointDelta.dy *
                              previous.height /
                              _previewSize.height;
                          final bounds = _sourceRect;
                          _centerX = bounds.center.dx;
                          _centerY = bounds.center.dy;
                        });
                      },
                      child: widget.aspectRatio == 1
                          ? ClipOval(child: _preview())
                          : ClipRect(child: _preview()),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l.photoCropHint,
              style: TextStyle(color: AppPalette.of(context).textSecondary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  const Icon(Icons.zoom_out_rounded),
                  Expanded(
                    child: Slider(
                      key: const ValueKey('photo-crop-zoom'),
                      value: _zoom,
                      min: 1,
                      max: 4,
                      label: l.photoCropZoom,
                      onChanged: _image == null
                          ? null
                          : (value) => setState(() => _zoom = value),
                    ),
                  ),
                  const Icon(Icons.zoom_in_rounded),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _image == null || _saving ? null : _save,
                  child: _saving
                      ? const CircularProgressIndicator()
                      : Text(l.profileUsePhoto),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview() => CustomPaint(
    painter: _CropPreview(
      image: _image,
      source: _image == null ? null : _sourceRect,
    ),
    child: const SizedBox.expand(),
  );
}

class _CropPreview extends CustomPainter {
  const _CropPreview({required this.image, required this.source});
  final ui.Image? image;
  final Rect? source;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(AppColors.surfaceHigh, BlendMode.src);
    if (image != null && source != null) {
      canvas.drawImageRect(
        image!,
        source!,
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
  }

  @override
  bool shouldRepaint(_CropPreview old) =>
      old.image != image || old.source != source;
}
