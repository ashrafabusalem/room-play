import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';

/// Opens when someone in the room is tapped. Pops with the chosen action; the
/// room carries it out.
class RoomMemberCard extends StatelessWidget {
  const RoomMemberCard({
    super.key,
    required this.user,
    required this.profile,
    required this.canGift,
    required this.canManage,
    required this.canSetRole,
    required this.canInviteToSeat,
  });

  final AppUser user;

  /// Null when signed out; completes with null when it could not be loaded.
  final Future<SocialProfile?>? profile;
  final bool canGift;
  final bool canManage;
  final bool canSetRole;
  final bool canInviteToSeat;

  @override
  Widget build(BuildContext context) => FutureBuilder<SocialProfile?>(
    future: profile,
    builder: (context, snapshot) => _card(
      context,
      snapshot.data,
      snapshot.connectionState == ConnectionState.done,
    ),
  );

  Widget _card(BuildContext context, SocialProfile? person, bool loaded) {
    final l = AppLocalizations.of(context);
    void choose(String action) => Navigator.pop(context, action);
    final available = person != null && !person.isBlocked && !person.blockedBy;
    final friendship = person?.friendshipStatus;
    final gifts =
        person?.gifts.fold<int>(0, (sum, gift) => sum + gift.receivedCount) ??
        0;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Container(
          key: const ValueKey('room-member-actions'),
          width: double.infinity,
          margin: const EdgeInsets.only(top: 44),
          decoration: BoxDecoration(
            color: AppPalette.of(context).bgElevated,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 54, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user.name,
                    textDirection: directionOf(user.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: user.id));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l.profileIdCopied)),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l.searchUserId(user.id),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppPalette.of(context).textSecondary,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            Icons.copy_rounded,
                            size: 13,
                            color: AppPalette.of(context).textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: _Plate(
                          icon: Icons.military_tech_rounded,
                          label: l.homeFriendLevel(user.level),
                          colors: const [Color(0xFF5B2BE0), Color(0xFF8A5BFF)],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: _Plate(
                          icon: Icons.card_giftcard_rounded,
                          label: l.roomCardGiftCount(gifts),
                          colors: const [Color(0xFFD5267F), Color(0xFFFF5FA8)],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (canGift)
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey('room-member-gift'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFE8437F),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => choose('gift'),
                            icon: const Icon(Icons.card_giftcard_rounded),
                            label: Text(
                              l.giftSendTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      if (available) ...[
                        const SizedBox(width: 8),
                        _Round(
                          key: const ValueKey('room-member-add-friend'),
                          icon: switch (friendship) {
                            'accepted' => Icons.how_to_reg_rounded,
                            'pending' => Icons.schedule_rounded,
                            _ => Icons.person_add_alt_1_rounded,
                          },
                          label: switch (friendship) {
                            'accepted' => l.socialAlreadyFriends,
                            'pending' =>
                              person.friendRequestDirection == 'received'
                                  ? l.socialRequestReceived
                                  : l.socialRequestPending,
                            _ => l.socialAddFriend,
                          },
                          color: AppColors.success,
                          // Someone who asked first is answered on the profile.
                          onPressed: friendship == 'accepted'
                              ? null
                              : friendship == 'pending'
                              ? person.friendRequestDirection == 'received'
                                    ? () => choose('profile')
                                    : null
                              : () => choose('friend'),
                        ),
                      ],
                      const SizedBox(width: 8),
                      _Round(
                        key: const ValueKey('room-member-mention'),
                        icon: Icons.alternate_email_rounded,
                        label: l.roomMention,
                        onPressed: () => choose('mention'),
                      ),
                      const SizedBox(width: 8),
                      _Round(
                        key: const ValueKey('room-member-profile'),
                        icon: Icons.person_outline_rounded,
                        label: l.roomViewProfile,
                        onPressed: () => choose('profile'),
                      ),
                    ],
                  ),
                  if (canManage) ...[
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (canSetRole)
                          _Manage(
                            key: const ValueKey('room-member-role'),
                            icon: Icons.shield_outlined,
                            label: user.isModerator
                                ? l.roomRemoveModerator
                                : l.roomMakeModerator,
                            onTap: () => choose('moderator'),
                          ),
                        if (canInviteToSeat)
                          _Manage(
                            key: const ValueKey('room-member-seat'),
                            icon: Icons.event_seat_outlined,
                            label: l.roomInviteToSpeak,
                            onTap: () => choose('invite-speaker'),
                          ),
                        _Manage(
                          key: const ValueKey('room-member-membership'),
                          icon: Icons.group_add_outlined,
                          label: l.roomInviteMembership,
                          onTap: () => choose('group-member'),
                        ),
                        _Manage(
                          key: const ValueKey('room-member-remove'),
                          icon: Icons.logout_rounded,
                          label: l.roomRemoveMember,
                          color: AppColors.danger,
                          onTap: () => choose('remove'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          child: AvatarCircle(user: user, size: 84),
        ),
      ],
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate({required this.icon, required this.label, required this.colors});

  final IconData icon;
  final String label;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 122),
    height: 42,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: colors),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.gold.withValues(alpha: .7)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: Colors.white),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Round extends IconButton {
  _Round({
    super.key,
    required IconData icon,
    required String label,
    required super.onPressed,
    Color color = Colors.white,
  }) : super(
         tooltip: label,
         icon: Icon(icon, size: 23),
         style: IconButton.styleFrom(
           fixedSize: const Size(48, 48),
           foregroundColor: color,
           backgroundColor: Colors.white10,
           disabledBackgroundColor: Colors.white10,
           disabledForegroundColor: Colors.white38,
         ),
       );
}

class _Manage extends StatelessWidget {
  const _Manage({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppPalette.of(context).textSecondary;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Column(
            children: [
              Icon(icon, size: 22, color: tint),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: tint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
