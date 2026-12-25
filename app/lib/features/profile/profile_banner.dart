import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/blurred_network_image.dart';

/// Shows the saved cover in the full profile and in-room profile.
class ProfileBanner extends StatelessWidget {
  const ProfileBanner({
    super.key,
    required this.imageUrl,
    this.onTap,
    this.editKey,
  });

  final String? imageUrl;
  final VoidCallback? onTap;
  final Key? editKey;

  @override
  Widget build(BuildContext context) {
    final placeholder = Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Padding(
        padding: EdgeInsetsDirectional.only(end: 24),
        child: Icon(
          Icons.image_outlined,
          size: 64,
          color: AppPalette.of(context).textTertiary,
        ),
      ),
    );

    return Semantics(
      label: onTap == null
          ? null
          : AppLocalizations.of(context).profileChangeBanner,
      button: onTap != null,
      child: GestureDetector(
        key: editKey,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.heroGradient,
                ),
                child: placeholder,
              ),
              if (imageUrl != null)
                BlurredNetworkImage(
                  url: imageUrl!,
                  fit: BoxFit.cover,
                  error: placeholder,
                ),
              if (onTap != null)
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: Padding(
                    padding: EdgeInsetsDirectional.all(12),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppPalette.of(context).bg,
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 17,
                        color: AppPalette.of(context).textPrimary,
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
