import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../core/theme/app_palette.dart';
import '../core/theme/app_theme.dart';
import '../data/models.dart';
import '../data/engagement_repository.dart';
import '../l10n/gen/app_localizations.dart';
import '../core/theme/app_colors.dart';
import 'blurred_network_image.dart';

/// Circular avatar rendered from the user's initials on a stable gradient.
///
/// Deliberately asset-free so the shell runs offline. Swap the [Container]
/// child for a `CachedNetworkImage` once real profile photos exist.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({
    super.key,
    required this.user,
    this.size = 44,
    this.ringColor,
    this.ringWidth = 2,
    this.showPresence = false,
    this.shape,
  });

  /// Replaces the circle, for example with an arch. The round frames and rings
  /// do not fit another shape, so they are left off.
  final BorderRadius? shape;

  final AppUser user;
  final double size;
  final Color? ringColor;
  final double ringWidth;
  final bool showPresence;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: shape == null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: user.avatarGradient,
        ),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: user.avatarUrl != null
          ? BlurredNetworkImage(
              url: user.avatarUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
            )
          : Text(
              user.initials,
              style: TextStyle(
                fontFamily: kFontFamily,
                fontFamilyFallback: kFontFallback,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
    );

    if (shape != null) return avatar;

    final framed = ValueListenableBuilder(
      valueListenable: CosmeticFrames.changes,
      builder: (context, equipment, _) {
        final style = equipment?.userId == user.id
            ? equipment?.style
            : user.avatarFrame;
        return CustomPaint(
          foregroundPainter: style == null ? null : AvatarFramePainter(style),
          child: avatar,
        );
      },
    );
    final portrait = ringColor == null
        ? framed
        : Container(
            padding: EdgeInsets.all(ringWidth),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringColor!, width: ringWidth),
            ),
            child: framed,
          );
    if (!showPresence) return portrait;
    final l = AppLocalizations.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        portrait,
        PositionedDirectional(
          end: 0,
          bottom: 0,
          child: Semantics(
            label: user.isOnline ? l.friendOnline : l.friendOffline,
            child: Container(
              key: ValueKey('avatar-presence-${user.id}'),
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: user.isOnline ? AppColors.success : AppColors.danger,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppPalette.of(context).surfaceHigh,
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Paint inside the avatar bounds so a frame never displaces compact seats.
class AvatarFramePainter extends CustomPainter {
  const AvatarFramePainter(this.style);
  final String style;
  @override
  void paint(Canvas canvas, Size size) {
    final colors = switch (style) {
      'aqua' => [AppColors.accent, AppColors.success, Colors.white],
      'gold' => [AppColors.gold, AppColors.warning, Colors.white],
      'rose' => [AppColors.levelPink, AppColors.danger, Colors.white],
      _ => [AppColors.primary, AppColors.levelPink, Colors.white],
    };
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = SweepGradient(colors: [...colors, colors.first])
          .createShader(rect);
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(
      center,
      radius - 3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = colors.first.withValues(alpha: 0.8),
    );
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 2;
      final point = center + Offset(math.sin(angle), math.cos(angle)) * radius;
      final diamond = Path()
        ..moveTo(point.dx, point.dy - 3)
        ..lineTo(point.dx + 3, point.dy)
        ..lineTo(point.dx, point.dy + 3)
        ..lineTo(point.dx - 3, point.dy)
        ..close();
      canvas.drawPath(diamond, Paint()..color = colors[i % colors.length]);
    }
  }

  @override
  bool shouldRepaint(AvatarFramePainter oldDelegate) =>
      oldDelegate.style != style;
}

/// Overlapping avatar row used on the home-screen room cards.
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.users,
    this.size = 24,
    this.max = 5,
    this.overlap = 8,
  });

  final List<AppUser> users;
  final double size;
  final int max;
  final double overlap;

  @override
  Widget build(BuildContext context) {
    final shown = users.take(max).toList();
    final step = size - overlap;

    return SizedBox(
      width: shown.isEmpty ? 0 : size + step * (shown.length - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppPalette.of(context).surfaceAlt,
                    width: 1.5,
                  ),
                ),
                child: AvatarCircle(user: shown[i], size: size),
              ),
            ),
        ],
      ),
    );
  }
}
