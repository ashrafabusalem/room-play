import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';

/// What this person wants to see and hear in rooms. Kept on the device; it
/// never changes the room for anyone else.
class RoomEffectSettings extends ChangeNotifier {
  RoomEffectSettings._();

  static final instance = RoomEffectSettings._();
  static const keys = ['gifts', 'sounds', 'entrances', 'banners', 'music'];

  final _off = <String>{};

  bool isOn(String key) => !_off.contains(key);
  bool get gifts => isOn('gifts');
  bool get sounds => isOn('sounds');
  bool get entrances => isOn('entrances');
  bool get banners => isOn('banners');
  bool get music => isOn('music');

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _off
      ..clear()
      ..addAll(keys.where((key) => prefs.getBool('room_effect_$key') == false));
    notifyListeners();
  }

  Future<void> set(String key, bool on) async {
    if (on ? !_off.remove(key) : !_off.add(key)) return;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(
      'room_effect_$key',
      on,
    );
  }
}

Future<void> showRoomEffectSettings(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final l = AppLocalizations.of(context);
        final settings = RoomEffectSettings.instance;
        return SafeArea(
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                Text(
                  l.roomEffectSettings,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l.roomEffectSettingsHelp,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppPalette.of(context).textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final (key, label) in [
                  ('gifts', l.roomEffectGifts),
                  ('sounds', l.roomEffectSounds),
                  ('entrances', l.roomEffectEntrances),
                  ('banners', l.roomEffectBanners),
                  ('music', l.roomEffectMusic),
                ])
                  SwitchListTile(
                    key: ValueKey('room-effect-$key'),
                    title: Text(label),
                    value: settings.isOn(key),
                    onChanged: (on) => unawaited(settings.set(key, on)),
                  ),
              ],
            ),
          ),
        );
      },
    );
