import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import 'room_courtroom_stage.dart';

Future<Map<String, String?>?> showCourtroomRolesSheet(
  BuildContext context, {
  required Room room,
}) {
  final selected = <String, String?>{
    for (final role in courtroomRoles)
      role:
          room.members.any(
            (person) => person.id == room.courtroomRoles[role]?.id,
          )
          ? room.courtroomRoles[role]?.id
          : null,
  };
  return showModalBottomSheet<Map<String, String?>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppPalette.of(context).bgElevated,
    builder: (sheet) => StatefulBuilder(
      builder: (context, update) {
        final l = AppLocalizations.of(context);
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .78,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                20,
                4,
                20,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.roomCourtManage,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(l.roomCourtRolesBody),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final role in courtroomRoles)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DropdownButtonFormField<String>(
                              key: ValueKey(
                                'courtroom-role-$role-${selected[role]}',
                              ),
                              initialValue: selected[role] ?? '',
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: courtroomRoleTitle(l, role),
                                prefixIcon: Icon(courtroomRoleIcon(role)),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: '',
                                  child: Text(l.roomCourtUnassigned),
                                ),
                                for (final person in room.members)
                                  DropdownMenuItem(
                                    value: person.id,
                                    enabled: !selected.entries.any(
                                      (entry) =>
                                          entry.key != role &&
                                          entry.value == person.id,
                                    ),
                                    child: Text(
                                      person.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (value) => update(() {
                                selected[role] = value == '' ? null : value;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    key: const ValueKey('courtroom-save-roles'),
                    onPressed: () => Navigator.pop(
                      sheet,
                      Map<String, String?>.from(selected),
                    ),
                    child: Text(l.engagementSave),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
