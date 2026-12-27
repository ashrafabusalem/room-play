import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import 'room_animal_effect.dart';
import 'room_dragon_effect.dart';
import 'room_video_gift.dart';

/// Tells everyone in the room who sent what. It slides in under the header and
/// stays while the full-screen animation plays behind it.
class RoomGiftBanner extends StatelessWidget {
  const RoomGiftBanner({
    super.key,
    required this.sender,
    required this.senderName,
    required this.detail,
    required this.emoji,
    required this.progress,
    this.animation,
    this.chain = 1,
  });

  final AppUser? sender;
  final String senderName;
  final String detail;
  final String emoji;
  final String? animation;
  final double progress;
  final int chain;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enter = Curves.easeOutCubic.transform(
      (progress / .1).clamp(0.0, 1.0),
    );
    final animal = AnimalGift.parse(animation);
    return Transform.translate(
      offset: Offset((rtl ? 1 : -1) * (1 - enter) * 360, 0),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Container(
          key: const ValueKey('room-gift-banner'),
          height: 56,
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [Color(0xFF1E9E63), Color(0xFF63B84A), Color(0xFF8A4FE0)],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.gold, width: 1.5),
            boxShadow: const [
              BoxShadow(color: Colors.black45, blurRadius: 18, spreadRadius: 1),
            ],
          ),
          child: Row(
            children: [
              if (sender != null)
                AvatarCircle(user: sender!, size: 42)
              else
                const CircleAvatar(
                  radius: 21,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.auto_awesome_rounded, color: Colors.white),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      senderName.isEmpty ? l.roomSystemSender : senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFFE9A3),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SizedBox.square(
                dimension: 46,
                child: animal != null
                    ? AnimalEffect(
                        animal: animal,
                        progress: .45,
                        thumbnail: true,
                      )
                    : VideoGift.parse(animation) != null
                    ? VideoGiftIcon(gift: VideoGift.parse(animation)!)
                    : animation == 'dragon'
                    ? const RoomDragonEffect(progress: .45, thumbnail: true)
                    : Center(
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
              ),
              if (chain > 1)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 2, end: 6),
                  child: Text(
                    '×$chain',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: Color(0xFFFFE9A3),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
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
