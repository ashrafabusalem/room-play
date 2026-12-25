import 'package:flutter/material.dart';

import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';

Future<bool?> showProfileEditDialog(
  BuildContext context,
  SocialProfile profile,
) {
  final auth = AuthScope.of(context);
  return showDialog<bool>(
    context: context,
    builder: (_) => _ProfileEditDialog(auth: auth, profile: profile),
  );
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({required this.auth, required this.profile});

  final AuthController auth;
  final SocialProfile profile;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _bio = TextEditingController(text: widget.profile.bio ?? '');
  late String _privacy = widget.profile.dmPrivacy;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final user = await SocialRepository(widget.auth.api).updateProfile(
        name: _name.text.trim(),
        bio: _bio.text.trim(),
        dmPrivacy: _privacy,
      );
      await widget.auth.applyProfileUpdate(user);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(l.profileEdit),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                enabled: !_saving,
                maxLength: 80,
                decoration: InputDecoration(labelText: l.authUsername),
                validator: (value) => (value ?? '').trim().length < 2
                    ? l.profileNameTooShort
                    : null,
              ),
              TextFormField(
                controller: _bio,
                enabled: !_saving,
                maxLength: 240,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l.profileBio,
                  hintText: l.profileBioHint,
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _privacy,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.profileMessagePrivacy),
                items: [
                  DropdownMenuItem(
                    value: 'everyone',
                    child: Text(l.profilePrivacyEveryone),
                  ),
                  DropdownMenuItem(
                    value: 'followers',
                    child: Text(l.profilePrivacyFollowers),
                  ),
                  DropdownMenuItem(
                    value: 'nobody',
                    child: Text(l.profilePrivacyNobody),
                  ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _privacy = value);
                      },
              ),
              if (_failed) ...[
                const SizedBox(height: 12),
                Text(l.errorNetwork),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(l.commonCancel),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l.profileSave),
          ),
        ],
      ),
    );
  }
}
