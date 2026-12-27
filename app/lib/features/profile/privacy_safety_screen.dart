import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';

class PrivacySafetyScreen extends StatefulWidget {
  const PrivacySafetyScreen({
    super.key,
    required this.messagePrivacy,
    this.showOnlineStatus = true,
  });

  final String messagePrivacy;
  final bool showOnlineStatus;

  @override
  State<PrivacySafetyScreen> createState() => _PrivacySafetyScreenState();
}

class _PrivacySafetyScreenState extends State<PrivacySafetyScreen> {
  late String _privacy = widget.messagePrivacy;
  List<AppUser>? _blocked;
  bool _blockedFailed = false;
  bool _saving = false;
  late bool _showOnline = widget.showOnlineStatus;
  bool _savingOnline = false;

  SocialRepository get _repository =>
      SocialRepository(AuthScope.of(context).api);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_blocked == null && !_blockedFailed) _loadBlocked();
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
    );
  }

  Future<void> _loadBlocked() async {
    if (_blockedFailed) setState(() => _blockedFailed = false);
    try {
      final users = await _repository.blockedUsers();
      if (mounted) setState(() => _blocked = users);
    } catch (_) {
      // An outage must not read as "you haven't blocked anyone".
      if (mounted) setState(() => _blockedFailed = true);
    }
  }

  Future<void> _setPrivacy(String value) async {
    final previous = _privacy;
    setState(() {
      _privacy = value;
      _saving = true;
    });
    try {
      await _repository.updateMessagePrivacy(value);
    } catch (_) {
      if (mounted) setState(() => _privacy = previous);
      _showError();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setOnlinePrivacy(bool value) async {
    final previous = _showOnline;
    setState(() {
      _showOnline = value;
      _savingOnline = true;
    });
    try {
      await _repository.updateOnlinePrivacy(value);
    } catch (_) {
      if (mounted) {
        setState(() => _showOnline = previous);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _savingOnline = false);
    }
  }

  Future<void> _unblock(AppUser user) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.privacyUnblockTitle(user.name)),
        content: Text(l10n.privacyUnblockBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.profileUnblock),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    try {
      await _repository.block(user.id, false);
      if (mounted) await _loadBlocked();
    } catch (_) {
      _showError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacySafetyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Material(
            color: AppPalette.of(context).surface,
            borderRadius: BorderRadius.circular(16),
            child: SwitchListTile.adaptive(
              key: const Key('online-privacy-switch'),
              secondary: const Icon(Icons.circle_outlined),
              title: Text(l10n.privacyOnlineTitle),
              subtitle: Text(l10n.privacyOnlineHint),
              value: _showOnline,
              onChanged: _savingOnline ? null : _setOnlinePrivacy,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.profileMessagePrivacy,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.privacyMessagesDescription,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('message-privacy-$_privacy'),
            initialValue: _privacy,
            decoration: InputDecoration(
              suffixIcon: _saving
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
            items: [
              DropdownMenuItem(
                value: 'everyone',
                child: Text(l10n.profilePrivacyEveryone),
              ),
              DropdownMenuItem(
                value: 'followers',
                child: Text(l10n.profilePrivacyFollowers),
              ),
              DropdownMenuItem(
                value: 'nobody',
                child: Text(l10n.profilePrivacyNobody),
              ),
            ],
            onChanged: _saving ? null : (value) => _setPrivacy(value!),
          ),
          const SizedBox(height: 30),
          Text(
            l10n.privacyBlockedAccounts,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.privacyBlockedDescription,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          ),
          const SizedBox(height: 12),
          if (_blockedFailed)
            Center(
              child: Column(
                children: [
                  Text(l10n.errorNetwork, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: _loadBlocked,
                    child: Text(l10n.engagementRetry),
                  ),
                ],
              ),
            )
          else if (_blocked == null)
            const Center(child: CircularProgressIndicator())
          else if (_blocked!.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                l10n.privacyNoBlockedAccounts,
                textAlign: TextAlign.center,
              ),
            )
          else
            Material(
              color: AppPalette.of(context).surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final user in _blocked!)
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary,
                        backgroundImage: user.avatarUrl == null
                            ? null
                            : NetworkImage(user.avatarUrl!),
                        child: user.avatarUrl == null
                            ? Text(user.initials)
                            : null,
                      ),
                      title: Text(
                        user.name,
                        textDirection: directionOf(user.name),
                      ),
                      trailing: TextButton(
                        onPressed: () => _unblock(user),
                        child: Text(l10n.profileUnblock),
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
