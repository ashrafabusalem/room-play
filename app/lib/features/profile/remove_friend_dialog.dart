import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/gen/app_localizations.dart';

/// Removing a friend cannot be undone from this side, so one stray tap in a
/// list must never be enough.
Future<bool> confirmRemoveFriend(BuildContext context, String name) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.socialRemoveFriendTitle(name)),
          content: Text(l.socialRemoveFriendBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l.commonCancel),
            ),
            FilledButton(
              key: const ValueKey('remove-friend-confirm'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l.socialRemoveFriend),
            ),
          ],
        ),
      ) ??
      false;
}
