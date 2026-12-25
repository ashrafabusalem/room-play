import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/search_repository.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import 'public_profile_screen.dart';

class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({super.key});

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  final _query = TextEditingController();
  final _sent = <String>{};
  final _sending = <String>{};
  List<AppUser> _friends = const [];
  List<FriendSuggestion> _suggestions = const [];
  List<AppUser> _people = const [];
  Timer? _debounce;
  int _generation = 0;
  bool _loading = false;
  bool _searched = false;
  bool _loadingDiscovery = true;
  bool _discoveryStarted = false;
  int _discoveryGeneration = 0;

  @override
  void initState() {
    super.initState();
    SocialRepository.friendshipChanges.addListener(_refreshFriendships);
  }

  void _refreshFriendships() {
    unawaited(_loadDiscovery());
    if (_query.text.trim().length >= 2) unawaited(_search());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_discoveryStarted) return;
    _discoveryStarted = true;
    unawaited(_loadDiscovery());
  }

  Future<void> _loadDiscovery() async {
    final generation = ++_discoveryGeneration;
    final repository = SocialRepository(AuthScope.of(context).api);
    try {
      final friends = await repository.friends();
      friends.sort(
        (a, b) => (b.isOnline ? 1 : 0).compareTo(a.isOnline ? 1 : 0),
      );
      if (mounted && generation == _discoveryGeneration) {
        setState(() => _friends = friends);
      }
    } catch (_) {
      // Keep any previously loaded friends while offline.
    }
    try {
      final suggestions = await repository.peopleSuggestions();
      if (mounted && generation == _discoveryGeneration) {
        setState(() => _suggestions = suggestions);
      }
    } catch (_) {
      // Search remains available if recommendations are unavailable.
    } finally {
      if (mounted && generation == _discoveryGeneration) {
        setState(() => _loadingDiscovery = false);
      }
    }
  }

  @override
  void dispose() {
    SocialRepository.friendshipChanges.removeListener(_refreshFriendships);
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    _generation++;
    setState(() {
      _people = const [];
      _searched = false;
      _loading = false;
    });
    if (value.trim().length >= 2) {
      _debounce = Timer(const Duration(milliseconds: 300), () {
        if (mounted) unawaited(_search());
      });
    }
  }

  Future<void> _search() async {
    _debounce?.cancel();
    final term = _query.text.trim();
    if (term.length < 2) return;
    final generation = ++_generation;
    setState(() => _loading = true);
    try {
      final auth = AuthScope.of(context);
      final result = await SearchRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).search(term);
      if (mounted && generation == _generation) {
        setState(() => _people = result.users);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _searched = true;
        });
      }
    }
  }

  Future<void> _add(AppUser user) async {
    if (_sent.contains(user.id) ||
        _sending.contains(user.id) ||
        user.friendshipStatus == 'accepted' ||
        user.friendshipStatus == 'pending' ||
        _friends.any((friend) => friend.id == user.id)) {
      return;
    }
    setState(() => _sending.add(user.id));
    try {
      await SocialRepository(AuthScope.of(context).api)
          .sendFriendRequest(user.id);
      if (mounted) {
        setState(() => _sent.add(user.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).socialRequestSent),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).socialRequestUnavailable,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending.remove(user.id));
    }
  }

  Future<void> _openProfile(AppUser user) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(userId: user.id),
      ),
    );
    if (mounted) _refreshFriendships();
  }

  Widget _personTile(AppUser user, {required bool isFriend, String? roomName}) {
    final l = AppLocalizations.of(context);
    final pending =
        user.friendshipStatus == 'pending' || _sent.contains(user.id);
    return ListTile(
      key: ValueKey(
        isFriend ? 'listed-friend-${user.id}' : 'add-friend-${user.id}',
      ),
      contentPadding: EdgeInsets.zero,
      leading: AvatarCircle(user: user, size: 44, showPresence: isFriend),
      title: Text(user.name, textDirection: directionOf(user.name)),
      subtitle: Text(
        roomName?.isNotEmpty == true
            ? roomName!
            : isFriend
            ? (user.isOnline ? l.friendOnline : l.friendOffline)
            : l.searchUserId(user.id),
      ),
      onTap: () => _openProfile(user),
      trailing: isFriend
          ? null
          : TextButton(
              onPressed:
                  pending || _sending.contains(user.id) || _loadingDiscovery
                  ? null
                  : () => _add(user),
              child: Text(
                pending
                    ? (user.friendRequestDirection == 'received'
                          ? l.socialRequestReceived
                          : l.socialRequested)
                    : l.socialAddFriend,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final searching = _query.text.trim().isNotEmpty;
    final friendIds = _friends.map((friend) => friend.id).toSet();
    bool isFriend(AppUser user) =>
        user.friendshipStatus == 'accepted' || friendIds.contains(user.id);
    final shownFriends = searching
        ? _people.where(isFriend).toList()
        : _friends;
    final shownOthers = searching
        ? _people.where((user) => !isFriend(user)).toList()
        : _suggestions
              .where((suggestion) => !isFriend(suggestion.user))
              .map((suggestion) => suggestion.user)
              .toList();
    final suggestedRoomNames = {
      for (final suggestion in _suggestions)
        suggestion.user.id: suggestion.roomName,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.socialAddFriend)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onChanged: _changed,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: l.socialFindPeopleHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l.searchClear,
                        onPressed: () {
                          _query.clear();
                          _changed('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          if (_loading || (!searching && _loadingDiscovery))
            const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 24),
              children: [
                if (searching)
                  Text(
                    l.socialFindPeopleHelp,
                    style: TextStyle(
                      color: AppPalette.of(context).textSecondary,
                      fontSize: 13,
                    ),
                  ),
                if (!searching || shownFriends.isNotEmpty) ...[
                  Text(
                    l.homeYourFriends,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (shownFriends.isEmpty && !_loadingDiscovery)
                    Text(
                      l.socialEmptyFriends,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                  for (final user in shownFriends)
                    _personTile(user, isFriend: true),
                  const SizedBox(height: 20),
                ],
                if (!searching || shownOthers.isNotEmpty) ...[
                  Text(
                    l.homeOtherPeople,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (shownOthers.isEmpty && !_loadingDiscovery)
                    Text(
                      l.homeOtherPeopleEmpty,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                  for (final user in shownOthers)
                    _personTile(
                      user,
                      isFriend: false,
                      roomName: searching ? null : suggestedRoomNames[user.id],
                    ),
                ],
                if (searching && _searched && _people.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Text(
                      l.socialNoPeople,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
