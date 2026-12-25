import 'package:flutter/material.dart';

import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';

Future<void> showRoomMembershipInvitation(
  BuildContext context,
  RoomMembershipInvitation invitation,
) => showDialog<void>(
  context: context,
  builder: (_) => _MembershipDialog(invitation: invitation),
);

class _MembershipDialog extends StatefulWidget {
  const _MembershipDialog({required this.invitation});
  final RoomMembershipInvitation invitation;

  @override
  State<_MembershipDialog> createState() => _MembershipDialogState();
}

class _MembershipDialogState extends State<_MembershipDialog> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _respond(bool accept) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final auth = AuthScope.of(context);
    try {
      await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).respondMembershipInvitation(widget.invitation.roomId, accept);
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l.roomMembershipInviteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l.roomMembershipInviteBody(
                widget.invitation.inviterName,
                widget.invitation.roomName,
              ),
            ),
            if (_failed) ...[const SizedBox(height: 12), Text(l.errorNetwork)],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.relationshipPopupLater),
          ),
          TextButton(
            onPressed: _busy ? null : () => _respond(false),
            child: Text(l.socialDecline),
          ),
          FilledButton(
            onPressed: _busy ? null : () => _respond(true),
            child: Text(l.socialAccept),
          ),
        ],
      ),
    );
  }
}
