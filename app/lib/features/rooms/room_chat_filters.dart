import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';

class RoomChatFilters extends StatelessWidget {
  const RoomChatFilters({
    super.key,
    required this.people,
    required this.selected,
    required this.onSelected,
  });
  final List<AppUser> people;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final options = [
      ('all', l.roomChatFilterAll, Icons.forum_outlined, null as AppUser?),
      (
        'me',
        l.roomChatFilterMe,
        Icons.person_outline_rounded,
        people.where((p) => p.isMe).firstOrNull,
      ),
      ('gifts', l.roomChatFilterGifts, Icons.card_giftcard_rounded, null),
      ('system', l.roomChatFilterActivity, Icons.campaign_outlined, null),
      for (final person in people.where((p) => !p.isMe))
        (
          'user:${person.id}',
          person.name,
          Icons.person_outline_rounded,
          person,
        ),
    ];
    final current =
        options.where((o) => o.$1 == selected).firstOrNull ?? options.first;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      child: TextButton.icon(
        key: const ValueKey('room-chat-filter'),
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          minimumSize: const Size(0, 30),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: current.$4 == null
            ? Icon(current.$3, size: 16)
            : AvatarCircle(user: current.$4!, size: 20),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                current.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ),
            const Icon(Icons.expand_more, size: 16),
          ],
        ),
        onPressed: () async {
          final choice = await showModalBottomSheet<String>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (ctx) =>
                _FilterPicker(options: options, selected: selected),
          );
          if (choice != null) onSelected(choice);
        },
      ),
    );
  }
}

class _FilterPicker extends StatefulWidget {
  const _FilterPicker({required this.options, required this.selected});
  final List<(String, String, IconData, AppUser?)> options;
  final String selected;
  @override
  State<_FilterPicker> createState() => _FilterPickerState();
}

class _FilterPickerState extends State<_FilterPicker> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final options = widget.options
        .where(
          (o) =>
              query.isEmpty ||
              o.$2.toLowerCase().contains(query.toLowerCase()) ||
              (o.$4?.id.contains(query) ?? false),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .65,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l.roomChatFilterTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                const CloseButton(),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                key: const Key('room-chat-filter-search'),
                decoration: InputDecoration(
                  hintText: l.searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => query = value.trim()),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final o = options[index];
                  return ListTile(
                    key: ValueKey(
                      'room-chat-filter-${o.$1.replaceFirst('user:', 'user-')}',
                    ),
                    leading: o.$4 == null
                        ? Icon(o.$3)
                        : AvatarCircle(user: o.$4!, size: 34),
                    title: Text(o.$2),
                    subtitle: o.$4 == null
                        ? null
                        : Text(l.profileIdLabel(o.$4!.id)),
                    trailing: widget.selected == o.$1
                        ? Icon(
                            Icons.check,
                            color: AppPalette.of(context).textPrimary,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, o.$1),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
