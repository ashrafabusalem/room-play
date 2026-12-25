import 'package:flutter/material.dart';

import 'room_spectacle.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import 'room_seat_reaction.dart';
import 'seat_microphone_badge.dart';

const courtroomRoles = [
  'judge',
  'lawyer_one',
  'lawyer_two',
  'defendant',
  'witness',
  'claimant',
];

String courtroomRoleTitle(AppLocalizations l, String role) => switch (role) {
  'judge' => l.roomCourtJudge,
  'lawyer_one' => l.roomCourtLawyerOne,
  'lawyer_two' => l.roomCourtLawyerTwo,
  'defendant' => l.roomCourtDefendant,
  'claimant' => l.roomCourtClaimant,
  _ => l.roomCourtWitness,
};

IconData courtroomRoleIcon(String role) => switch (role) {
  'judge' => Icons.gavel_rounded,
  'lawyer_one' || 'lawyer_two' => Icons.work_outline_rounded,
  'defendant' || 'claimant' => Icons.person_outline_rounded,
  _ => Icons.record_voice_over_rounded,
};

class RoomCourtroomStage extends StatelessWidget {
  const RoomCourtroomStage({
    super.key,
    required this.room,
    required this.audience,
    required this.onSeatTap,
    required this.onSeatHold,
    required this.onUserTap,
    this.onManage,
  });
  final Room room;
  final Widget audience;
  final ValueChanged<Seat> onSeatTap;
  final ValueChanged<Seat> onSeatHold;
  final ValueChanged<AppUser> onUserTap;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    Widget roleSeat(int index, {bool judge = false}) {
      final seat = room.seats[index];
      final role = courtroomRoles[index];
      final assigned = room.courtroomRoles[role];
      final avatar = SizedBox.square(
        dimension: judge ? 38 : 32,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (seat.user == null)
              Icon(
                seat.locked ? Icons.lock_rounded : courtroomRoleIcon(role),
                size: judge ? 28 : 23,
                color: p.light ? AppColors.warning : AppColors.gold,
              )
            else
              SeatReactionOverlay(
                reaction: seat.reaction,
                child: RoomGlow(
                  host: judge,
                  child: AvatarCircle(user: seat.user!, size: judge ? 38 : 32),
                ),
              ),
            if (seat.micLocked || seat.user?.micLocked == true)
              const SeatMicrophoneBadge()
            else if (seat.user != null)
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    seat.user!.micMuted
                        ? Icons.mic_off_rounded
                        : Icons.mic_rounded,
                    size: 12,
                    color: seat.user!.micMuted
                        ? AppColors.danger
                        : AppColors.success,
                  ),
                ),
              ),
          ],
        ),
      );
      final title = Text(
        courtroomRoleTitle(l, role),
        maxLines: 2,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: judge ? 12 : 10,
          color: p.textPrimary,
        ),
      );
      final name = Text(
        seat.user?.name ?? assigned?.name ?? l.roomCourtUnassigned,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 10, color: p.textSecondary),
      );
      return Material(
        key: ValueKey('courtroom-seat-$role'),
        color: p.surface.withValues(alpha: p.light ? .9 : .72),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: AppColors.gold.withValues(alpha: judge ? .6 : .25),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => seat.user != null && seat.user?.isMe != true
              ? onUserTap(seat.user!)
              : onSeatTap(seat),
          onLongPress: () => onSeatHold(seat),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                const SizedBox(width: 4),
                avatar,
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [title, const SizedBox(height: 3), name],
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      );
    }

    Widget pair(int leading, int trailing) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: roleSeat(leading)),
          const SizedBox(width: 6),
          Expanded(child: roleSeat(trailing)),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.balance_rounded,
                color: AppColors.gold,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.roomTypeCourtroom,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onManage != null)
                IconButton(
                  key: const ValueKey('courtroom-manage'),
                  tooltip: l.roomCourtManage,
                  onPressed: onManage,
                  icon: const Icon(
                    Icons.edit_rounded,
                    color: AppColors.gold,
                    size: 19,
                  ),
                ),
            ],
          ),
          if (room.seats.isNotEmpty)
            SizedBox(width: 190, child: roleSeat(0, judge: true)),
          if (room.seats.length >= 3) ...[
            const SizedBox(height: 6),
            pair(1, 2),
          ],
          if (room.seats.length >= 6) ...[
            const SizedBox(height: 6),
            pair(5, 3),
          ],
          if (room.seats.length >= 5) ...[
            const SizedBox(height: 6),
            SizedBox(width: 190, child: roleSeat(4)),
          ],
          const SizedBox(height: 8),
          Text(
            l.roomCourtAudience,
            style: TextStyle(color: p.textSecondary, fontSize: 10),
          ),
          const SizedBox(height: 2),
          audience,
        ],
      ),
    );
  }
}
