import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/group_chat_repository.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';

class GroupEditorScreen extends StatefulWidget {
  const GroupEditorScreen({
    super.key,
    this.groupId,
    this.existingMembers = const {},
  });
  final String? groupId;
  final Set<String> existingMembers;
  @override
  State<GroupEditorScreen> createState() => _GroupEditorScreenState();
}

class _GroupEditorScreenState extends State<GroupEditorScreen> {
  final _name = TextEditingController();
  final _search = TextEditingController();
  final _selected = <String>{};
  List<AppUser>? _friends;
  bool _started = false, _error = false, _saving = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    try {
      final friends = await SocialRepository(AuthScope.of(context).api)
          .friends();
      if (mounted) {
        setState(() {
          _friends = friends
              .where((u) => !widget.existingMembers.contains(u.id))
              .toList();
          _error = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _save() async {
    if (_saving ||
        _selected.isEmpty ||
        (widget.groupId == null && _name.text.trim().isEmpty)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = GroupChatRepository(AuthScope.of(context).api);
      if (widget.groupId == null) {
        final conversation = await repo.create(
          _name.text.trim(),
          _selected.toList(),
        );
        if (mounted) Navigator.pop(context, conversation);
      } else {
        for (final id in _selected.toList()) {
          await repo.add(widget.groupId!, id);
          _selected.remove(id);
        }
        if (mounted) Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = _search.text.trim().toLowerCase();
    final friends =
        _friends
            ?.where(
              (u) =>
                  u.name.toLowerCase().contains(query) || u.id.contains(query),
            )
            .toList() ??
        [];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupId == null ? l.groupNew : l.groupAddMembers),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.groupId == null) ...[
                    TextField(
                      key: const ValueKey('group-name'),
                      controller: _name,
                      maxLength: 80,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: l.groupName),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    l.groupSelectFriends,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: l.messagesSearchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_selected.length} / ${29 - (widget.existingMembers.isEmpty ? 0 : widget.existingMembers.length - 1)}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: AppPalette.of(context).textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (_error) ...[
              Text(l.errorNetwork, textAlign: TextAlign.center),
              TextButton(onPressed: _load, child: Text(l.engagementRetry)),
            ],
            Expanded(
              child: _friends == null && !_error
                  ? const Center(child: CircularProgressIndicator())
                  : friends.isEmpty
                  ? Center(
                      child: Text(
                        l.groupFriendsEmpty,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: friends.length,
                      itemBuilder: (_, i) {
                        final user = friends[i];
                        return CheckboxListTile(
                          key: ValueKey('group-friend-${user.id}'),
                          secondary: AvatarCircle(user: user, size: 40),
                          title: Text(user.name),
                          subtitle: Text(user.id),
                          value: _selected.contains(user.id),
                          onChanged: _saving
                              ? null
                              : (selected) => setState(() {
                                  if (selected == true &&
                                      _selected.length +
                                              widget.existingMembers.length <
                                          (widget.groupId == null ? 29 : 30)) {
                                    _selected.add(user.id);
                                  } else {
                                    _selected.remove(user.id);
                                  }
                                }),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: FilledButton.icon(
                key: const ValueKey('group-save'),
                onPressed:
                    !_saving &&
                        _selected.isNotEmpty &&
                        (widget.groupId != null || _name.text.trim().isNotEmpty)
                    ? _save
                    : null,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.group_add_rounded),
                label: Text(
                  widget.groupId == null ? l.groupCreate : l.groupAddMembers,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
