import 'package:flutter/material.dart';

import '../../data/group_chat_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';
import 'group_editor_screen.dart';

class GroupDetailsScreen extends StatefulWidget {
  const GroupDetailsScreen({super.key, required this.id});
  final String id;
  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  GroupChatDetails? _details;
  GroupChatRepository? _repo;
  bool _error = false, _saving = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    _repo = GroupChatRepository(AuthScope.of(context).api);
    _load();
  }

  Future<void> _load() async {
    try {
      final details = await _repo!.details(widget.id);
      if (mounted) {
        setState(() {
          _details = details;
          _error = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _rename() async {
    var name = _details!.conversation.name;
    final l = AppLocalizations.of(context);
    final value = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.groupRename),
        content: TextFormField(
          initialValue: name,
          onChanged: (value) => name = value,
          maxLength: 80,
          decoration: InputDecoration(labelText: l.groupName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(l.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              if (name.trim().isNotEmpty) {
                Navigator.pop(c, name.trim());
              }
            },
            child: Text(l.engagementSave),
          ),
        ],
      ),
    );
    if (value != null) await _mutate(() => _repo!.rename(widget.id, value));
  }

  Future<bool> _confirm(String text) async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            content: Text(text),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.engagementConfirm),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    bool leave = false,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await action();
      if (!mounted) return;
      if (leave) {
        Navigator.pop(context, true);
      } else {
        await _load();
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
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final details = _details;
    return Scaffold(
      appBar: AppBar(title: Text(details?.conversation.name ?? l.groupMembers)),
      body: details == null && !_error
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error) ...[
                    Text(l.groupUnavailable),
                    TextButton(
                      onPressed: _load,
                      child: Text(l.engagementRetry),
                    ),
                  ],
                  if (details != null) ...[
                    const CircleAvatar(
                      radius: 36,
                      child: Icon(Icons.groups_rounded, size: 36),
                    ),
                    const SizedBox(height: 20),
                    if (details.isOwner) ...[
                      ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: Text(l.groupRename),
                        enabled: !_saving,
                        onTap: _rename,
                      ),
                      ListTile(
                        leading: const Icon(Icons.person_add_alt_rounded),
                        title: Text(l.groupAddMembers),
                        enabled: !_saving,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute<Object?>(
                              builder: (_) => GroupEditorScreen(
                                groupId: widget.id,
                                existingMembers: details.members
                                    .map((u) => u.id)
                                    .toSet(),
                              ),
                            ),
                          );
                          if (mounted) await _load();
                        },
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      '${l.groupMembers} (${details.members.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    for (final user in details.members)
                      ListTile(
                        leading: AvatarCircle(user: user, size: 42),
                        title: Text(user.name),
                        subtitle: Text(
                          user.id == details.ownerId ? l.groupOwner : user.id,
                        ),
                        trailing:
                            details.isOwner &&
                                user.id != AuthScope.of(context).publicId
                            ? IconButton(
                                tooltip: l.groupRemove,
                                onPressed: _saving
                                    ? null
                                    : () async {
                                        if (await _confirm(
                                          l.groupRemoveConfirm,
                                        )) {
                                          await _mutate(
                                            () => _repo!.remove(
                                              widget.id,
                                              user.id,
                                            ),
                                          );
                                        }
                                      },
                                icon: const Icon(Icons.person_remove_outlined),
                              )
                            : null,
                      ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              final id = AuthScope.of(context).publicId;
                              if (id != null &&
                                  await _confirm(l.groupLeaveConfirm)) {
                                await _mutate(
                                  () => _repo!.remove(widget.id, id),
                                  leave: true,
                                );
                              }
                            },
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(l.groupLeave),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
