import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_country.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import 'profile_banner.dart';

/// Edge-to-edge cover with the profile sheet rising over it and the avatar
/// seated on the seam. Used by the full profile and the in-room profile.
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
    this.countryCode,
    this.joinedYear,
    this.onAvatarTap,
    this.onBannerTap,
    this.uploading = false,
    this.coverHeight = 200,
  });

  final AppUser user;
  final String? bannerUrl;
  final String? bio;
  final String? countryCode;
  final int? joinedYear;
  final VoidCallback onCopyId;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onBannerTap;
  final bool uploading;
  final double coverHeight;
  final Key idKey;
  final Key avatarKey;
  final Key bannerKey;

  static const _sheetOverlap = 28.0;
  static const _avatarSize = 96.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final seam = coverHeight - _sheetOverlap;
    return Column(
      children: [
        SizedBox(
          height: seam + _avatarSize / 2 + 8,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: coverHeight,
                child: ProfileBanner(
                  imageUrl: bannerUrl,
                  onTap: onBannerTap,
                  editKey: bannerKey,
                  radius: 0,
                  editPadding: const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    _sheetOverlap + 12,
                  ),
                ),
              ),
              // Keeps the white bar buttons readable over any photo.
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 110,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black54, Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: seam,
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.bg,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(_sheetOverlap),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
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
                          AvatarCircle(user: user, size: _avatarSize),
                          if (uploading)
                            const Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black45,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(30),
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                ),
                              ),
                            ),
                          if (onAvatarTap != null)
                            const PositionedDirectional(
                              end: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 14,
                                backgroundColor: AppColors.primary,
                                child: Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
          child: Column(
            children: [
              Text(
                user.name,
                textDirection: directionOf(user.name),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  LevelBadge(level: user.level),
                  _Tag(
                    leading: Icon(
                      Icons.circle,
                      size: 8,
                      color: user.isOnline
                          ? AppColors.success
                          : palette.textTertiary,
                    ),
                    label: user.isOnline ? l.friendOnline : l.friendOffline,
                  ),
                  if (countryCode != null)
                    _Tag(
                      label:
                          '${RoomCountry(code: countryCode!, nameEn: '', nameAr: '', roomCount: 0).flag} $countryCode',
                    ),
                  if (joinedYear != null)
                    _Tag(label: l.profileMemberSince(joinedYear!)),
                ],
              ),
              ProfileIdButton(key: idKey, id: user.id, onTap: onCopyId),
              if (bio?.trim().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    bio!,
                    textDirection: directionOf(bio!),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tap-to-copy user ID.
class ProfileIdButton extends StatelessWidget {
  const ProfileIdButton({
    super.key,
    required this.id,
    required this.onTap,
    this.color,
  });

  final String id;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).profileIdLabel(id);
    final tint = color ?? AppPalette.of(context).textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                textDirection: directionOf(label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: tint, fontSize: 12),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.copy_rounded, color: tint, size: 13),
          ],
        ),
      ),
    );
  }
}

/// Following, followers and friends as one tappable strip.
class ProfileStatStrip extends StatelessWidget {
  const ProfileStatStrip({super.key, required this.stats});

  final List<({Key key, int value, String label, VoidCallback? onTap})> stats;

  static String compact(int value) {
    String scaled(double number, String unit) {
      final text = number.toStringAsFixed(1);
      return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}$unit';
    }

    if (value >= 1000000) {
      return scaled((value / 100000).floor() / 10, 'M');
    }
    if (value >= 10000) return scaled((value / 100).floor() / 10, 'K');
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final (index, stat) in stats.indexed) ...[
            if (index > 0)
              SizedBox(
                height: 26,
                child: VerticalDivider(width: 1, color: palette.line),
              ),
            Expanded(
              child: InkWell(
                key: stat.key,
                onTap: stat.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      Text(
                        compact(stat.value),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        stat.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.leading});
  final String label;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surfaceHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 5)],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
