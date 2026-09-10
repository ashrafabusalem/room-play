import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../data/room_repository.dart';
import '../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import 'room_screen.dart';
import '../search/search_screen.dart';
import '../profile/social_hub_screen.dart';

/// Rooms tab.
///
/// NOTE: this screen was not in the delivered mockup — it is in the bottom nav
/// but never drawn. Built here to match the established style so the nav works
/// end to end; expect it to be redesigned.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<Room> _rooms = const [];
  bool _loaded = false;
  bool _loading = false;
  bool _favoritesOnly = false;
  List<Room> _favorites = const [];
  final Set<String> _saving = {};
  Timer? _refreshTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    unawaited(_load());
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_load()),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() => _loading = true);
    final auth = AuthScope.of(context);
    try {
      final repository = RoomRepository(auth.api, currentUserId: auth.publicId);
      final rooms = await repository.rooms();
      if (mounted) setState(() => _rooms = rooms);
      final favorites = await repository.rooms(favorites: true);
      if (mounted && _saving.isEmpty) setState(() => _favorites = favorites);
    } catch (_) {
      // Pull to refresh gives the user a direct retry when offline.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _favoritesOnly ? _favorites : _rooms;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.gutter,
              12,
              AppSizes.gutter,
              0,
            ),
            child: Row(
              children: [
                Text(
                  AppLocalizations.of(context).roomsTitle,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const Spacer(),
                CircleIconButton(
                  icon: Icons.search_rounded,
                  background: Colors.transparent,
                  size: 36,
                  iconSize: 24,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SearchScreen(roomsOnly: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(AppLocalizations.of(context).filterAll),
                  selected: !_favoritesOnly,
                  onSelected: (_) => setState(() => _favoritesOnly = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(AppLocalizations.of(context).favoriteRooms),
                  selected: _favoritesOnly,
                  onSelected: (_) => setState(() => _favoritesOnly = true),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  label: Text(AppLocalizations.of(context).friendsOnline),
                  avatar: const Icon(Icons.people_outline),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SocialHubScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: rooms.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 320,
                          child: Center(
                            child: _loading
                                ? const CircularProgressIndicator()
                                : Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Text(
                                      _favoritesOnly
                                          ? AppLocalizations.of(context)
                                                .noFavoriteRooms
                                          : AppLocalizations.of(context)
                                                .gameNoRooms,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    )
                  : GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.gutter,
                        0,
                        AppSizes.gutter,
                        24,
                      ),
                      itemCount: rooms.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.92,
                          ),
                      itemBuilder: (context, i) => _RoomCard(
                        room: rooms[i],
                        saved: _favorites.any((r) => r.id == rooms[i].id),
                        onSave: _saving.contains(rooms[i].id)
                            ? null
                            : () => _save(rooms[i]),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(Room room) async {
    final saved = _favorites.any((r) => r.id == room.id);
    setState(() => _saving.add(room.id));
    try {
      final auth = AuthScope.of(context);
      await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).favorite(room.id, !saved);
      if (mounted) {
        setState(
          () => _favorites = saved
              ? _favorites.where((r) => r.id != room.id).toList()
              : [..._favorites, room],
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(room.id));
    }
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room, required this.saved, this.onSave});

  final Room room;
  final bool saved;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final gradient =
        AppColors.avatarGradients[room.id.hashCode.abs() %
            AppColors.avatarGradients.length];

    return Material(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: room.imageUrl == null
                          ? const Center(
                              child: Icon(
                                Icons.graphic_eq_rounded,
                                size: 34,
                                color: Colors.white,
                              ),
                            )
                          : Image.network(room.imageUrl!, fit: BoxFit.cover),
                    ),
                    PositionedDirectional(
                      end: 4,
                      top: 4,
                      child: IconButton.filledTonal(
                        tooltip: saved
                            ? AppLocalizations.of(context).unsaveRoom
                            : AppLocalizations.of(context).saveRoom,
                        onPressed: onSave,
                        icon: Icon(
                          saved
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: AppColors.gold,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.danger,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              AppLocalizations.of(context).roomLiveBadge,
                              style: const TextStyle(
                                fontFamily: kFontFamily,
                                fontFamilyFallback: kFontFallback,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    textDirection: directionOf(room.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: kFontFamily,
                      fontFamilyFallback: kFontFallback,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      AvatarStack(users: room.members, size: 18, max: 3),
                      const Spacer(),
                      const Icon(
                        Icons.person_rounded,
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${room.memberCount}',
                        style: const TextStyle(
                          fontFamily: kFontFamily,
                          fontFamilyFallback: kFontFallback,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
