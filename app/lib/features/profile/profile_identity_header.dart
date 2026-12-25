import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import 'profile_banner.dart';

/// One identity treatment for the account tab and the in-room profile sheet.
class ProfileIdentityHeader extends StatelessWidget {
  const ProfileIdentityHeader({
    super.key,
    required this.user,
    required this.onCopyId,
    required this.idKey,
    required this.avatarKey,
    required this.bannerKey,
    this.bannerUrl,
    this.bio,
    this.onAvatarTap,
    this.onBannerTap,
    this.trailing,
    this.showPresence = false,
  });

  final AppUser user;
  final String? bannerUrl;
  final String? bio;
  final VoidCallback onCopyId;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onBannerTap;
  final Key idKey;
  final Key avatarKey;
  final Key bannerKey;
  final Widget? trailing;
  final bool showPresence;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 250,
          child: Stack(
            children: [
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                height: 210,
                child: ProfileBanner(
                  imageUrl: bannerUrl,
                  onTap: onBannerTap,
                  editKey: bannerKey,
                ),
              ),
              PositionedDirectional(
                start: 16,
                bottom: 0,
                child: Semantics(
                  label: onAvatarTap == null ? null : l.profileChangePhoto,
                  button: onAvatarTap != null,
                  child: GestureDetector(
                    key: avatarKey,
                    onTap: onAvatarTap,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: palette.bg,
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        children: [
                          AvatarCircle(user: user, size: 80),
                          if (onAvatarTap != null)
                            const PositionedDirectional(
                              end: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 13,
                                backgroundColor: AppColors.primary,
                                child: Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (trailing != null)
                PositionedDirectional(end: 0, bottom: 0, child: trailing!),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  user.name,
                  textDirection: directionOf(user.name),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 8),
            LevelBadge(level: user.level),
          ],
        ),
        if (showPresence)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 8,
                  color: user.isOnline ? AppColors.success : AppColors.danger,
                ),
                const SizedBox(width: 5),
                Text(
                  user.isOnline ? l.friendOnline : l.friendOffline,
                  style: TextStyle(fontSize: 11, color: palette.textSecondary),
                ),
              ],
            ),
          ),
        InkWell(
          key: idKey,
          onTap: onCopyId,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.profileIdLabel(user.id),
                  textDirection: directionOf(l.profileIdLabel(user.id)),
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
                const SizedBox(width: 6),
                Icon(Icons.copy_rounded, color: palette.textTertiary, size: 13),
              ],
            ),
          ),
        ),
        if (bio?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 3),
          Text(
            bio!,
            textDirection: directionOf(bio!),
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}
