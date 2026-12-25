import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../data/models.dart';
import '../../widgets/entrance_banner.dart';
import 'app_colors.dart';
import 'appearance_controller.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = AppearanceScope.maybeOf(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.appearanceTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final choice in [
            (ThemeMode.light, Icons.light_mode_rounded, l.appearanceLight),
            (ThemeMode.dark, Icons.dark_mode_rounded, l.appearanceDark),
            (
              ThemeMode.system,
              Icons.brightness_auto_rounded,
              l.appearanceSystem,
            ),
          ])
            Card(
              child: ListTile(
                key: ValueKey('appearance-${choice.$1.name}'),
                leading: Icon(choice.$2),
                title: Text(choice.$3),
                selected: controller.mode == choice.$1,
                trailing: controller.mode == choice.$1
                    ? const Icon(Icons.check_circle_rounded)
                    : null,
                onTap: () => controller.setMode(choice.$1),
              ),
            ),
          const SizedBox(height: 24),
          Text(l.entranceTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(l.entranceHint),
          const SizedBox(height: 14),
          const _EntrancePicker(),
        ],
      ),
    );
  }
}

class _EntrancePicker extends StatefulWidget {
  const _EntrancePicker();
  @override
  State<_EntrancePicker> createState() => _EntrancePickerState();
}

class _EntrancePickerState extends State<_EntrancePicker> {
  int _replay = 0;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = AppearanceScope.maybeOf(context)!;
    final active = controller.entrance;
    return Column(
      children: [
        Container(
          height: 114,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: RadialGradient(
              radius: 1,
              colors: [active.colors.$3, AppColors.bg],
            ),
          ),
          child: active == EntranceStyle.off
              ? Icon(active.icon, color: Colors.white54, size: 32)
              : EntranceBanner(
                  key: ValueKey(_replay),
                  style: active,
                  user: AppUser(id: '', name: l.entranceYou, isMe: true),
                  preview: true,
                ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final (style, name) in [
              (EntranceStyle.nova, l.entranceNova),
              (EntranceStyle.royal, l.entranceRoyal),
              (EntranceStyle.pulse, l.entrancePulse),
              (EntranceStyle.off, l.entranceOff),
            ])
              ChoiceChip(
                key: ValueKey('entrance-${style.name}'),
                label: Text(name),
                selected: style == active,
                showCheckmark: false,
                side: style == active
                    ? BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 1.6,
                      )
                    : null,
                avatar: Icon(style.icon, size: 18, color: style.colors.$1),
                onSelected: (_) {
                  controller.setEntrance(style);
                  setState(() => _replay++);
                },
              ),
          ],
        ),
      ],
    );
  }
}
