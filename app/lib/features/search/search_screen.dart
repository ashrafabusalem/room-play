import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_repository.dart';
import '../../data/search_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/room_thumbnail.dart';
import '../auth/auth_controller.dart';
import '../profile/public_profile_screen.dart';
import '../rooms/room_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.roomsOnly = false});
  final bool roomsOnly;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  SearchResults? results;
  List<Room> suggestedRooms = const [];
  bool loading = false;
  bool suggestionsLoading = false;
  bool suggestionsStarted = false;
  Timer? debounce;
  int searchGeneration = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!suggestionsStarted) {
      suggestionsStarted = true;
      unawaited(_loadSuggestedRooms());
    }
  }

  Future<void> _loadSuggestedRooms() async {
    setState(() => suggestionsLoading = true);
    try {
      final auth = AuthScope.of(context);
      final rooms = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).rooms();
      if (mounted) setState(() => suggestedRooms = rooms.take(8).toList());
    } catch (_) {
      // The room-name and ID guidance is still useful while offline.
    } finally {
      if (mounted) setState(() => suggestionsLoading = false);
    }
  }

  void _queryChanged(String value) {
    if (!widget.roomsOnly) return;
    debounce?.cancel();
    searchGeneration++;
    setState(() {
      results = null;
      loading = false;
    });
    if (value.trim().length >= 2) {
      debounce = Timer(const Duration(milliseconds: 300), () {
        if (mounted) unawaited(_search());
      });
    }
  }

  Future<void> _search() async {
    debounce?.cancel();
    final query = controller.text.trim();
    if (query.length < 2) return;
    final generation = ++searchGeneration;
    setState(() => loading = true);
    try {
      final auth = AuthScope.of(context);
      final value = await SearchRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).search(query);
      if (mounted && generation == searchGeneration) {
        setState(() => results = value);
      }
    } catch (_) {
      if (mounted && generation == searchGeneration) {
        setState(() => results = const SearchResults(users: [], rooms: []));
      }
    } finally {
      if (mounted && generation == searchGeneration) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  Widget _roomTile(Room room, AppLocalizations l) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: AppPalette.of(context).surface,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        key: ValueKey('search-room-${room.id}'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room))),
        leading: RoomThumbnail(room: room, size: 44),
        title: Text(room.name, textDirection: directionOf(room.name)),
        subtitle: Text(l.searchRoomDetails(room.numericId, room.memberCount)),
        trailing: Transform.flip(
          flipX: Directionality.of(context) == TextDirection.rtl,
          child: const Icon(Icons.chevron_right_rounded, size: 20),
        ),
      ),
    ),
  );

  Widget _suggestions(AppLocalizations l, {String query = ''}) {
    final normalized = query.toLowerCase();
    final matches = suggestedRooms
        .where(
          (room) =>
              normalized.isEmpty ||
              room.name.toLowerCase().contains(normalized) ||
              room.numericId.contains(normalized),
        )
        .toList();
    final rooms = widget.roomsOnly && query.length >= 2 && results != null
        ? results!.rooms
        : matches;
    final remoteResults =
        widget.roomsOnly && query.length >= 2 && results != null;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
      children: [
        Text(
          widget.roomsOnly ? l.searchRoomPrompt : l.searchPrompt,
          style: TextStyle(
            color: AppPalette.of(context).textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 20),
        if (rooms.isNotEmpty) ...[
          Text(
            remoteResults ? l.searchRooms : l.searchRoomSuggestions,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final room in rooms) _roomTile(room, l),
        ] else if (!loading && !suggestionsLoading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              remoteResults ? l.searchRoomEmpty : l.searchRoomNoSuggestions,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppPalette.of(context).textSecondary),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = controller.text.trim();
    final empty =
        results != null && results!.rooms.isEmpty && results!.users.isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomsOnly ? l.searchRooms : l.searchTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: controller,
              autofocus: !widget.roomsOnly,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              onChanged: _queryChanged,
              decoration: InputDecoration(
                hintText: widget.roomsOnly ? l.searchRoomHint : l.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: widget.roomsOnly
                    ? query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l.searchClear,
                              onPressed: () {
                                controller.clear();
                                _queryChanged('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                    : IconButton(
                        onPressed: _search,
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
              ),
            ),
          ),
          if (loading || suggestionsLoading) const LinearProgressIndicator(),
          Expanded(
            child: widget.roomsOnly
                ? _suggestions(l, query: query)
                : results == null
                ? _suggestions(l)
                : empty
                ? Center(child: Text(l.searchEmpty))
                : ListView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      4,
                      16,
                      24,
                    ),
                    children: [
                      if (!widget.roomsOnly &&
                          results?.users.isNotEmpty == true) ...[
                        Text(
                          l.searchPeople,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        for (final user in results!.users)
                          Material(
                            color: AppPalette.of(context).surface,
                            child: ListTile(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      PublicProfileScreen(userId: user.id),
                                ),
                              ),
                              leading: AvatarCircle(user: user, size: 42),
                              title: Text(user.name),
                              subtitle: Text(l.searchUserId(user.id)),
                            ),
                          ),
                      ],
                      if (results?.rooms.isNotEmpty == true) ...[
                        if (results!.users.isNotEmpty)
                          const SizedBox(height: 20),
                        Text(
                          l.searchRooms,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        for (final room in results!.rooms) _roomTile(room, l),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
