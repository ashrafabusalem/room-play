import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../data/models.dart';
import 'blurred_network_image.dart';

/// Room artwork with the same fallback for Home and room search.
class RoomThumbnail extends StatelessWidget {
  const RoomThumbnail({super.key, required this.room, this.size = 52});

  final Room room;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gradient =
        AppColors.avatarGradients[room.id.hashCode.abs() %
            AppColors.avatarGradients.length];
    final imageUrl = room.imageUrl?.trim();
    Widget fallback() => const Center(
      child: Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 24),
    );

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(size * .27),
      ),
      child: imageUrl == null || imageUrl.isEmpty
          ? fallback()
          : BlurredNetworkImage(
              url: imageUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 3).round(),
              error: fallback(),
            ),
    );
  }
}
