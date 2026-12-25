import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/search_repository.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/room_thumbnail.dart';

class RoomInviteSheet extends StatefulWidget {
  const RoomInviteSheet({
    super.key,
    required this.room,
    required this.api,
    required this.currentUserId,
  });

  final Room room;
  final ApiClient api;
  final String? currentUserId;

  @override
  State<RoomInviteSheet> createState() => _RoomInviteSheetState();
}

class _RoomInviteSheetState extends State<RoomInviteSheet> {
  final _query = TextEditingController();
  final _sending = <String>{};
  final _invited = <String>{};
  Timer? _searchTimer;
  int _searchVersion = 0;
  List<AppUser>? _friends;
  List<AppUser>? _results;
  bool _friendsError = false;
  bool _searchError = false;
  bool _searching = false;

  late final _social = SocialRepository(widget.api);
  late final _search = SearchRepository(
    widget.api,
    currentUserId: widget.currentUserId,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_loadFriends());
  }

  Future<void> _loadFriends() async {
    setState(() {
      _friends = null;
      _friendsError = false;
    });
    try {
      final friends = await _social.friends();
      if (mounted) setState(() => _friends = friends);
    } catch (_) {
      if (mounted) setState(() => _friendsError = true);
    }
  }

  void _queryChanged(String value) {
    _searchTimer?.cancel();
    final version = ++_searchVersion;
    final term = value.trim();
    setState(() {
      _results = null;
      _searchError = false;
      _searching = term.length >= 2;
    });
    if (term.length < 2) return;
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_searchPeople(term, version)),
    );
  }

  Future<void> _searchPeople(String term, int version) async {
    if (mounted) {
      setState(() {
        _searching = true;
        _searchError = false;
      });
    }
    try {
      final people = (await _search.search(term)).users;
      if (mounted && version == _searchVersion) {
        setState(() {
          _results = people;
          _searching = false;
        });
      }
    } catch (_) {
      if (mounted && version == _searchVersion) {
        setState(() {
          _searching = false;
          _searchError = true;
        });
      }
    }
  }

  Future<void> _invite(AppUser person) async {
    if (_sending.contains(person.id) || _invited.contains(person.id)) return;
    setState(() => _sending.add(person.id));
    try {
      await _social.inviteToRoom(widget.room.id, person.id);
      if (!mounted) return;
      setState(() => _invited.add(person.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).socialInvited)),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).roomInviteSendError),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending.remove(person.id));
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final term = _query.text.trim();
    final searchMode = term.length >= 2;
    final memberIds = widget.room.members.map((member) => member.id).toSet();
    final people = (searchMode ? _results : _friends)
        ?.where(
          (person) =>
              person.id != widget.currentUserId &&
              !memberIds.contains(person.id),
        )
        .toList(growable: false);
    final loading = searchMode
        ? _searching
        : _friends == null && !_friendsError;
    final error = searchMode ? _searchError : _friendsError;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: FractionallySizedBox(
          heightFactor: keyboard > 0 ? .95 : .82,
          child: Column(
            key: const ValueKey('room-invite-sheet'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.roomInviteTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: l.commonCancel,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppPalette.of(context).surfaceAlt,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        RoomThumbnail(room: widget.room, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.room.name,
                                textDirection: directionOf(widget.room.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                l.roomIdLabel(widget.room.numericId),
                                style: TextStyle(
                                  color: AppPalette.of(context).textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  key: const ValueKey('room-invite-search'),
                  controller: _query,
                  onChanged: _queryChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: l.roomInviteSearchHint,
                    suffixIcon: term.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l.commonCancel,
                            onPressed: () {
                              _query.clear();
                              _queryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              if (term.isNotEmpty && !searchMode)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 20, 0),
                  child: Text(
                    l.roomInviteSearchShort,
                    style: TextStyle(
                      color: AppPalette.of(context).textSecondary,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 8),
                child: Text(
                  searchMode ? l.roomInviteSearchResults : l.socialFriends,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: loading
                    ? Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: searchMode
                              ? l.roomInviteSearching
                              : l.roomInviteLoadingFriends,
                        ),
                      )
                    : error
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              searchMode
                                  ? l.roomInviteSearchError
                                  : l.roomInviteLoadError,
                              textAlign: TextAlign.center,
                            ),
                            TextButton(
                              onPressed: () => searchMode
                                  ? unawaited(
                                      _searchPeople(term, ++_searchVersion),
                                    )
                                  : unawaited(_loadFriends()),
                              child: Text(l.roomLinkRetry),
                            ),
                          ],
                        ),
                      )
                    : people == null || people.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Text(
                            searchMode
                                ? l.roomInviteNoResults
                                : l.roomInviteNoFriends,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppPalette.of(context).textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          0,
                          20,
                          20,
                        ),
                        itemCount: people.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final person = people[index];
                          final sent = _invited.contains(person.id);
                          final sending = _sending.contains(person.id);
                          return Material(
                            key: ValueKey('room-invite-user-${person.id}'),
                            color: AppPalette.of(context).surfaceAlt,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                12,
                                10,
                                12,
                                10,
                              ),
                              child: Row(
                                children: [
                                  AvatarCircle(user: person, size: 44),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          person.name,
                                          textDirection: directionOf(
                                            person.name,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          l.roomIdLabel(person.id),
                                          style: TextStyle(
                                            color: AppPalette.of(context)
                                                .textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: sent || sending
                                        ? null
                                        : () => unawaited(_invite(person)),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      minimumSize: const Size(76, 38),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    child: sending
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            sent
                                                ? l.roomInviteSent
                                                : l.roomInviteAction,
                                          ),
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
      ),
    );
  }
}
