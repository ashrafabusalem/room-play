import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_palette.dart';
import 'game_motion.dart';

/// Fills an image slot while loading, then briefly unblurs the first frame.
/// Without a server-provided thumbnail the placeholder cannot be the photo
/// itself; it uses the app palette instead of leaving an empty rectangle.
class BlurredNetworkImage extends StatelessWidget {
  const BlurredNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.placeholder,
    this.error,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;
  final Widget? placeholder;
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => SizedBox(
      width: width,
      height: height,
      child: placeholder ?? const BlurredImagePlaceholder(),
    );

    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => error ?? fallback(),
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        if (frame == null) return fallback();
        return TweenAnimationBuilder<double>(
          key: ValueKey('image-reveal-$url'),
          tween: Tween(begin: 8, end: 0),
          duration: gameMotionDuration(context, 320),
          builder: (context, blur, image) => ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: image,
          ),
          child: child,
        );
      },
    );
  }
}

class BlurredImagePlaceholder extends StatelessWidget {
  const BlurredImagePlaceholder({super.key});

  @override
  Widget build(BuildContext context) => GameShimmer(
    child: ClipRect(
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.heroGradient),
          child: Center(
            child: Icon(
              Icons.image_outlined,
              size: 34,
              color: AppPalette.of(context).textTertiary,
            ),
          ),
        ),
      ),
    ),
  );
}
