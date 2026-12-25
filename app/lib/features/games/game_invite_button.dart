import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/room_repository.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';

class GameInviteButton extends StatelessWidget {
  const GameInviteButton({super.key, required this.roomId, required this.game});
  final String roomId, game;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).gameInvite,
    icon: const Icon(Icons.person_add_alt_1),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _InviteSheet(roomId: roomId, game: game),
    ),
  );
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.roomId, required this.game});
  final String roomId, game;
  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  List<AppUser>? _people;
  final _sent = <String>{}, _sending = <String>{};
  bool _started = false, _error = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = false);
    final auth = AuthScope.of(context);
    try {
      final friends = await SocialRepository(auth.api).friends();
      final room = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).show(widget.roomId);
      final people = <String, AppUser>{
        for (final u in [...friends, ...room.members])
          if (u.id != auth.publicId) u.id: u,
      };
      if (mounted) setState(() => _people = people.values.toList());
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _send(AppUser user) async {
    if (_sending.contains(user.id) || _sent.contains(user.id)) return;
    setState(() => _sending.add(user.id));
    try {
      await AuthScope.of(context).api.post(
        '/rooms/${widget.roomId}/game-invitations/${user.id}',
        body: {'game': widget.game},
      );
      if (mounted) setState(() => _sent.add(user.id));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).gameInviteFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending.remove(user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(l.gameInvite, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l.gameInviteHint),
            const SizedBox(height: 12),
            Expanded(
              child: _error
                  ? Center(
                      child: TextButton(
                        onPressed: _load,
                        child: Text(l.boardGameRetry),
                      ),
                    )
                  : _people == null
                  ? const Center(child: CircularProgressIndicator())
                  : _people!.isEmpty
                  ? Center(child: Text(l.gameInviteEmpty))
                  : ListView(
                      children: [
                        for (final user in _people!)
                          ListTile(
                            leading: AvatarCircle(user: user, size: 40),
                            title: Text(user.name),
                            trailing: TextButton(
                              onPressed:
                                  _sending.contains(user.id) ||
                                      _sent.contains(user.id)
                                  ? null
                                  : () => _send(user),
                              child: Text(
                                _sent.contains(user.id)
                                    ? l.socialInvited
                                    : l.gameInvite,
                              ),
                            ),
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
