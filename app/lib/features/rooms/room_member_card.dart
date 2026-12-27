import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';

/// What can be done with someone in the room, shown when they are tapped. Pops
/// with the chosen action; the room carries it out.
class RoomMemberCard extends StatelessWidget {
  const RoomMemberCard({
    super.key,
    required this.user,
    required this.profile,
    required this.canGift,
    required this.canManage,
    required this.canSetRole,
    required this.canInviteToSeat,
    required this.canMute,
    required this.canRemoveFromSeat,
    this.isMe = false,
    this.micOn = false,
  });

  final AppUser user;

  /// Null when signed out; completes with null when it could not be loaded.
  final Future<SocialProfile?>? profile;
  final bool canGift;
  final bool canManage;
  final bool canSetRole;
  final bool canInviteToSeat;
  final bool canMute;
  final bool canRemoveFromSeat;

  /// My own seat: the choices are my microphone and leaving.
  final bool isMe;
  final bool micOn;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void choose(String action) => Navigator.pop(context, action);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const ValueKey('room-member-actions'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(context, l),
            const SizedBox(height: 12),
            _Option(
              key: const ValueKey('room-member-profile'),
              icon: Icons.person_outline_rounded,
              label: l.roomViewProfile,
              onTap: () => choose('profile'),
            ),
            if (canGift)
              _Option(
                key: const ValueKey('room-member-gift'),
                icon: Icons.card_giftcard_rounded,
                label: l.giftSendTitle,
                color: const Color(0xFFFF5FA8),
                onTap: () => choose('gift'),
              ),
            if (isMe) ...[
              _Option(
                key: const ValueKey('room-member-my-mic'),
                icon: micOn ? Icons.mic_off_rounded : Icons.mic_rounded,
                label: micOn ? l.roomCloseMicrophone : l.roomOpenMicrophone,
                onTap: () => choose('my-mic'),
              ),
              _Option(
                key: const ValueKey('room-member-leave-seat'),
                icon: Icons.event_seat_outlined,
                label: l.roomLeaveSeat,
                color: AppColors.danger,
                onTap: () => choose('leave-seat'),
              ),
            ],
            if (canMute)
              _Option(
                key: const ValueKey('room-member-mute'),
                icon: Icons.mic_off_rounded,
                label: l.roomCloseMicrophone,
                onTap: () => choose('mute'),
              ),
            if (canRemoveFromSeat)
              _Option(
                key: const ValueKey('room-member-unseat'),
                icon: Icons.event_seat_outlined,
                label: l.roomRemoveFromSeat,
                color: AppColors.danger,
                onTap: () => choose('seat-remove'),
              ),
            if (!isMe) ...[
              const SizedBox(height: 10),
              FutureBuilder<SocialProfile?>(
                future: profile,
                builder: (context, snapshot) => _more(l, snapshot.data, choose),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l) {
    final secondary = AppPalette.of(context).textSecondary;
    return Row(
      children: [
        AvatarCircle(user: user, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                textDirection: directionOf(user.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: user.id));
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l.profileIdCopied)));
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          l.searchUserId(user.id),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: secondary),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(Icons.copy_rounded, size: 13, color: secondary),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        LevelBadge(level: user.level),
      ],
    );
  }

  /// Smaller choices that are used less often.
  Widget _more(
    AppLocalizations l,
    SocialProfile? person,
    ValueChanged<String> choose,
  ) {
    final available = person != null && !person.isBlocked && !person.blockedBy;
    final friendship = person?.friendshipStatus;
    final askedMe = person?.friendRequestDirection == 'received';
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (available)
              _Small(
                key: const ValueKey('room-member-add-friend'),
                icon: switch (friendship) {
                  'accepted' => Icons.how_to_reg_rounded,
                  'pending' => Icons.schedule_rounded,
                  _ => Icons.person_add_alt_1_rounded,
                },
                label: switch (friendship) {
                  'accepted' => l.socialAlreadyFriends,
                  'pending' =>
                    askedMe ? l.socialRequestReceived : l.socialRequestPending,
                  _ => l.socialAddFriend,
                },
                color: AppColors.success,
                // Someone who asked first is answered on the profile.
                onTap: switch (friendship) {
                  'accepted' => null,
                  'pending' => askedMe ? () => choose('profile') : null,
                  _ => () => choose('friend'),
                },
              ),
            _Small(
              key: const ValueKey('room-member-mention'),
              icon: Icons.alternate_email_rounded,
              label: l.roomMention,
              onTap: () => choose('mention'),
            ),
            if (canInviteToSeat)
              _Small(
                key: const ValueKey('room-member-seat'),
                icon: Icons.event_seat_outlined,
                label: l.roomInviteToSpeak,
                onTap: () => choose('invite-speaker'),
              ),
          ],
        ),
        if (canManage)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (canSetRole)
                _Small(
                  key: const ValueKey('room-member-role'),
                  icon: Icons.shield_outlined,
                  label: user.isModerator
                      ? l.roomRemoveModerator
                      : l.roomMakeModerator,
                  onTap: () => choose('moderator'),
                ),
              _Small(
                key: const ValueKey('room-member-membership'),
                icon: Icons.group_add_outlined,
                label: l.roomInviteMembership,
                onTap: () => choose('group-member'),
              ),
              _Small(
                key: const ValueKey('room-member-remove'),
                icon: Icons.logout_rounded,
                label: l.roomRemoveMember,
                color: AppColors.danger,
                onTap: () => choose('remove'),
              ),
            ],
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: AppPalette.of(context).surfaceHigh,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 50,
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w600, color: color),
        ),
        onTap: onTap,
      ),
    ),
  );
}

class _Small extends StatelessWidget {
  const _Small({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = color ?? AppPalette.of(context).textSecondary;
    final tint = onTap == null ? base.withValues(alpha: .45) : base;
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
