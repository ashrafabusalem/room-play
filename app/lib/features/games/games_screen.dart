import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/arcade_frame.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import '../create/create_room_screen.dart';
import 'pool_screen.dart';
import 'room_pool_screen.dart';
import 'ludo_screen.dart';
import 'spy_game_screen.dart';
import 'truth_or_dare_screen.dart';
import 'game_artwork.dart';

enum CatalogFilter { all, board, party, local }

enum CatalogGame { pool, ludo, spy, truth, cards }

extension CatalogDetails on CatalogGame {
  String title(AppLocalizations l) => switch (this) {
    CatalogGame.pool => l.poolTitle,
    CatalogGame.ludo => l.ludoTitle,
    CatalogGame.spy => l.spyTitle,
    CatalogGame.truth => l.truthDareTitle,
    CatalogGame.cards => l.cardsTitle,
  };
  bool get local => this == CatalogGame.pool || this == CatalogGame.ludo;
  bool get live => this != CatalogGame.cards;
  String players(AppLocalizations l) => switch (this) {
    CatalogGame.pool => l.catalogTwo,
    CatalogGame.ludo || CatalogGame.cards => l.catalogTwoFour,
    CatalogGame.spy => l.catalogThreePlus,
    CatalogGame.truth => l.catalogTwoPlus,
  };
  String description(AppLocalizations l) => switch (this) {
    CatalogGame.pool => l.catalogPool,
    CatalogGame.ludo => l.catalogLudo,
    CatalogGame.spy => l.catalogSpy,
    CatalogGame.truth => l.catalogTruth,
    CatalogGame.cards => l.catalogCards,
  };
}

class GamesScreen extends StatefulWidget {
  const GamesScreen({
    super.key,
    this.initialFilter = CatalogFilter.all,
    this.game,
  });
  final CatalogFilter initialFilter;
  final CatalogGame? game;
  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  CatalogFilter _filter = CatalogFilter.all;
  String _query = '';
  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final games = CatalogGame.values
        .where(
          (g) =>
              (widget.game == null || widget.game == g) &&
              ('${g.title(l)} ${g.name}').toLowerCase().contains(
                _query.trim().toLowerCase(),
              ) &&
              switch (_filter) {
                CatalogFilter.all => true,
                CatalogFilter.board => g.local,
                CatalogFilter.party => !g.local,
                CatalogFilter.local => g.local,
              },
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.game?.title(l) ?? l.gamesTitle)),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.game == null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.catalogIntro,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: l.catalogSearch,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final f in CatalogFilter.values)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                selected: _filter == f,
                                onSelected: (_) => setState(() => _filter = f),
                                label: Text(switch (f) {
                                  CatalogFilter.all => l.filterAll,
                                  CatalogFilter.board => l.filterBoard,
                                  CatalogFilter.party => l.filterParty,
                                  CatalogFilter.local => l.catalogLocal,
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: games.isEmpty
                  ? Center(child: Text(l.catalogNoResults))
                  : ListView.separated(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        0,
                        16,
                        24,
                      ),
                      itemCount: games.length,
                      separatorBuilder: (_, i) => const SizedBox(height: 14),
                      itemBuilder: (context, i) {
                        final game = games[i];
                        return Container(
                          decoration: BoxDecoration(
                            color: AppPalette.of(context).surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppPalette.of(context).line,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    GameArtwork(game: game.name),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            game.title(l),
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            game.players(l),
                                            style: const TextStyle(
                                              color: AppColors.gold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  game.description(l),
                                  style: TextStyle(
                                    color: AppPalette.of(context).textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (!game.live)
                                  Text(
                                    l.catalogPending,
                                    style: const TextStyle(
                                      color: AppColors.warning,
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      ArcadeFrame(
                                        radius: 999,
                                        tint: AppColors.gold,
                                        step: i % 4,
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(64, 48),
                                          ),
                                          onPressed: () => _open(game, true),
                                          icon: const Icon(Icons.add),
                                          label: Text(l.catalogCreate),
                                        ),
                                      ),
                                      ArcadeFrame(
                                        radius: 999,
                                        step: (i + 1) % 4,
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(64, 48),
                                            foregroundColor: AppPalette.of(
                                              context,
                                            ).textPrimary,
                                          ),
                                          onPressed: () => _open(game, false),
                                          icon: const Icon(
                                            Icons.group_outlined,
                                          ),
                                          label: Text(l.catalogJoin),
                                        ),
                                      ),
                                      if (game.local)
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.accent,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  settings: const RouteSettings(
                                                    name: '/games/local',
                                                  ),
                                                  builder: (_) =>
                                                      game == CatalogGame.pool
                                                      ? const PoolScreen()
                                                      : const LudoScreen(),
                                                ),
                                              ),
                                          child: Text(l.catalogLocal),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(CatalogGame game, bool create) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/games/picker'),
      builder: (_) => GameRoomPicker(game: game, create: create),
    ),
  );
}

/// Choosing a room is read-only until the user taps it.
class GameRoomPicker extends StatefulWidget {
  const GameRoomPicker({super.key, required this.game, required this.create});
  final CatalogGame game;
  final bool create;
  @override
  State<GameRoomPicker> createState() => _GameRoomPickerState();
}

class _GameRoomPickerState extends State<GameRoomPicker> {
  List<Room>? _rooms;
  bool _error = false, _busy = false, _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _rooms = null;
      _error = false;
    });
    final auth = AuthScope.of(context);
    try {
      final rooms = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).rooms(allPages: true);
      if (mounted) {
        setState(
          () => _rooms = rooms
              .where(
                (r) =>
                    !r.isClosed &&
                    (!widget.create ||
                        (auth.publicId != null && r.hostId == auth.publicId) ||
                        r.members.any(
                          (u) => u.isMe && (u.isHost || u.isModerator),
                        )),
              )
              .toList(),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _enter(Room room, {bool alreadyJoined = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final auth = AuthScope.of(context);
      final joined = alreadyJoined
          ? room
          : await RoomRepository(
              auth.api,
              currentUserId: auth.publicId,
            ).join(room.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: '/games/${widget.game.name}'),
          builder: (_) => switch (widget.game) {
            CatalogGame.pool => RoomPoolScreen(room: joined),
            CatalogGame.ludo => LudoScreen(room: joined),
            CatalogGame.spy => SpyGameScreen(room: joined),
            CatalogGame.truth => TruthOrDareScreen(room: joined),
            CatalogGame.cards => throw StateError('Not deployed'),
          },
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newRoom() async {
    final room = await Navigator.of(
      context,
    ).push<Room>(MaterialPageRoute(builder: (_) => const CreateRoomScreen()));
    if (room != null && mounted) {
      await _enter(room, alreadyJoined: true);
      if (mounted) await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.game.title(l))),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.create ? l.catalogCreate : l.catalogJoin,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(widget.create ? l.catalogHostHint : l.catalogJoinHint),
                    if (widget.game == CatalogGame.spy ||
                        widget.game == CatalogGame.truth)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(l.catalogSeatsHint),
                      ),
                  ],
                ),
              ),
              if (_busy) const LinearProgressIndicator(),
              Expanded(
                child: _error
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l.errorNetwork),
                            TextButton(
                              onPressed: _load,
                              child: Text(l.boardGameRetry),
                            ),
                          ],
                        ),
                      )
                    : _rooms == null
                    ? const Center(child: CircularProgressIndicator())
                    : _rooms!.isEmpty
                    ? Center(
                        child: Text(
                          widget.create ? l.catalogNoHostRoom : l.gameNoRooms,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: _rooms!.length,
                        itemBuilder: (context, i) {
                          final room = _rooms![i];
                          return ListTile(
                            leading: Icon(
                              room.isLocked
                                  ? Icons.lock_outline
                                  : Icons.graphic_eq,
                              color: AppColors.accent,
                            ),
                            title: Text(
                              room.name,
                              textDirection: directionOf(room.name),
                            ),
                            subtitle: Text(l.catalogMembers(room.memberCount)),
                            trailing: Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? Icons.chevron_left
                                  : Icons.chevron_right,
                            ),
                            onTap: _busy ? null : () => _enter(room),
                          );
                        },
                      ),
              ),
              if (widget.create && !_error && _rooms != null && _rooms!.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _busy ? null : _newRoom,
                    child: Text(l.catalogNewRoom),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
