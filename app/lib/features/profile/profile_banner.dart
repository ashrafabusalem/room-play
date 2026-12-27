import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/blurred_network_image.dart';

/// Shows the saved cover in the full profile and in-room profile.
class ProfileBanner extends StatelessWidget {
  const ProfileBanner({
    super.key,
    required this.imageUrl,
    this.onTap,
    this.editKey,
    this.radius = 22,
    this.editPadding = const EdgeInsets.all(12),
  });

  final String? imageUrl;
  final VoidCallback? onTap;
  final Key? editKey;

  /// Zero for the edge-to-edge cover of the full profile.
  final double radius;

  /// Keeps the camera button clear of whatever overlaps the cover's lower edge.
  final EdgeInsets editPadding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: onTap == null
          ? null
          : AppLocalizations.of(context).profileChangeBanner,
      button: onTap != null,
      child: GestureDetector(
        key: editKey,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ProfileCoverArt(),
              if (imageUrl != null)
                BlurredNetworkImage(
                  url: imageUrl!,
                  fit: BoxFit.cover,
                  error: const ProfileCoverArt(),
                ),
              if (onTap != null)
                Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: Padding(
                    padding: editPadding,
                    child: const CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.black45,
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The cover for anyone without a photo: stage light over the brand gradient,
/// so an unfinished profile still looks deliberate.
class ProfileCoverArt extends StatelessWidget {
  const ProfileCoverArt({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.heroFrom, AppColors.primary, AppColors.createCardTo],
      ),
    ),
    child: CustomPaint(painter: _StagePainter(), size: Size.infinite),
  );
}

class _StagePainter extends CustomPainter {
  const _StagePainter();

  @override
  void paint(Canvas canvas, Size size) {
    void glow(Offset center, double radius, Color color) => canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    glow(
      Offset(size.width * .85, size.height * .1),
      size.width * .5,
      AppColors.levelPink.withValues(alpha: .45),
    );
    glow(
      Offset(size.width * .1, size.height * .9),
      size.width * .5,
      AppColors.accent.withValues(alpha: .4),
    );
    // Fixed seed: the same quiet scatter of light on every profile and frame.
    final random = math.Random(7);
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        .6 + random.nextDouble() * 1.6,
        Paint()
          ..color = Colors.white.withValues(
            alpha: .15 + random.nextDouble() * .4,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_StagePainter oldDelegate) => false;
}
