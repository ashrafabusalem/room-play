import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';

class RoomLikeButton extends StatelessWidget {
  const RoomLikeButton({
    super.key,
    required this.liked,
    required this.onPressed,
    this.size = 44,
    this.backgroundColor,
  });

  final bool liked;
  final VoidCallback? onPressed;
  final double size;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      toggled: liked,
      child: IconButton(
        tooltip: liked ? l.roomUnlike : l.roomLike,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: Size.square(size),
          minimumSize: Size.square(size),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.zero,
          backgroundColor: backgroundColor,
          disabledBackgroundColor: backgroundColor,
        ),
        icon: RoomLikeIcon(liked: liked),
      ),
    );
  }
}

class RoomLikeIcon extends StatelessWidget {
  const RoomLikeIcon({super.key, required this.liked, this.size = 22});

  final bool liked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final outline = AppPalette.of(context).textSecondary;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: liked ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, fill, _) => Stack(
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: size,
            color: Color.lerp(outline, AppColors.danger, fill),
          ),
          Positioned.fill(
            child: ClipRect(
              clipper: _HeartFill(fill),
              child: Icon(
                Icons.favorite_rounded,
                size: size,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeartFill extends CustomClipper<Rect> {
  const _HeartFill(this.fill);

  final double fill;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, size.height * (1 - fill), size.width, size.height);

  @override
  bool shouldReclip(_HeartFill oldClipper) => oldClipper.fill != fill;
}
