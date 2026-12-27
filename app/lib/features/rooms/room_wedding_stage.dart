import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import 'room_theme.dart';
import 'room_seat_reaction.dart';
import 'seat_microphone_badge.dart';

/// Wedding seats are arches, like the gate a couple stands under.
class WeddingArch extends StatelessWidget {
  const WeddingArch({super.key, required this.size, this.user, this.child});

  final double size;
  final AppUser? user;
  final Widget? child;

  static BorderRadius shape(double size) => BorderRadius.vertical(
    top: Radius.circular(size / 2),
    bottom: Radius.circular(size * .16),
  );

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.gold.withValues(alpha: .14),
      borderRadius: shape(size),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: shape(size),
      border: Border.all(color: AppColors.gold, width: 1.5),
    ),
    child: user == null
        ? child
        : AvatarCircle(user: user!, size: size, shape: shape(size)),
  );
}

class RoomWeddingStage extends StatelessWidget {
  const RoomWeddingStage({
    super.key,
    required this.room,
    required this.onSeatTap,
    required this.onSeatHold,
    required this.onUserTap,
    required this.guests,
    this.onManage,
  });
  final Room room;
  final ValueChanged<Seat> onSeatTap;
  final ValueChanged<Seat> onSeatHold;
  final ValueChanged<AppUser> onUserTap;
  final Widget guests;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onManage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const SizedBox(width: 32, height: 32, child: WeddingRings()),
                const SizedBox(width: 10),
                const Spacer(),
                if (onManage != null)
                  IconButton(
                    key: const ValueKey('wedding-manage'),
                    tooltip: l.roomWeddingManage,
                    onPressed: onManage,
                    icon: const Icon(
                      Icons.edit_rounded,
                      color: AppColors.gold,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Row(
            children: [
              for (var i = 0; i < 2 && i < room.seats.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: AppColors.levelPink,
                      size: 19,
                    ),
                  ),
                Expanded(
                  child: Material(
                    key: ValueKey(
                      i == 0 ? 'wedding-groom-seat' : 'wedding-bride-seat',
                    ),
                    color: p.surface.withValues(alpha: p.light ? .75 : .35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                      side: BorderSide(
                        color: AppColors.gold.withValues(alpha: .42),
                      ),
                    ),
                    child: InkWell(
                      onLongPress: () => onSeatHold(room.seats[i]),
                      borderRadius: BorderRadius.circular(22),
                      onTap: () =>
                          room.seats[i].user != null &&
                              room.seats[i].user?.isMe != true
                          ? onUserTap(room.seats[i].user!)
                          : onSeatTap(room.seats[i]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 8,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              i == 0 ? l.roomWeddingGroom : l.roomWeddingBride,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: p.light ? p.textPrimary : AppColors.gold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox.square(
                              dimension: 54,
                              child: Stack(
                                alignment: Alignment.center,
                                fit: StackFit.expand,
                                children: [
                                  if ((room.seats[i].user ??
                                          (i == 0
                                              ? room.weddingGroom
                                              : room.weddingBride))
                                      case final displayed?)
                                    SeatReactionOverlay(
                                      reaction: room.seats[i].reaction,
                                      child: WeddingArch(
                                        size: 54,
                                        user: displayed,
                                      ),
                                    )
                                  else if (room.seats[i].locked)
                                    const WeddingArch(
                                      size: 54,
                                      child: Icon(
                                        Icons.lock_rounded,
                                        color: AppColors.gold,
                                      ),
                                    )
                                  else
                                    const WeddingArch(
                                      size: 54,
                                      child: SizedBox.square(
                                        dimension: 32,
                                        child: WeddingRings(),
                                      ),
                                    ),
                                  if (room.seats[i].micLocked ||
                                      room.seats[i].user?.micLocked == true)
                                    const SeatMicrophoneBadge(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              room.seats[i].user?.name ??
                                  (i == 0
                                      ? room.weddingGroom?.name
                                      : room.weddingBride?.name) ??
                                  l.roomWeddingUnassigned,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        guests,
      ],
    );
  }
}

class RoomCinemaScreen extends StatelessWidget {
  const RoomCinemaScreen({super.key, this.player, this.onChoose});
  final Widget? player;
  final VoidCallback? onChoose;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
      child: Material(
        key: const ValueKey('cinema-screen'),
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.gold.withValues(alpha: .3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  const Icon(
                    Icons.theaters_rounded,
                    color: AppColors.gold,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.roomCinemaScreen,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  if (onChoose != null && player != null)
                    IconButton(
                      key: const ValueKey('cinema-choose-video'),
                      visualDensity: VisualDensity.compact,
                      tooltip: l.roomCinemaChoose,
                      onPressed: onChoose,
                      icon: const Icon(Icons.video_library_outlined, size: 20),
                    ),
                ],
              ),
            ),
            player ??
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.local_movies_outlined,
                          size: 36,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l.roomCinemaEmpty,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if (onChoose != null)
                          TextButton(
                            key: const ValueKey('cinema-choose-video'),
                            onPressed: onChoose,
                            child: Text(l.roomCinemaChoose),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
