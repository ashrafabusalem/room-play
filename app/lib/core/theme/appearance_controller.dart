import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum EntranceStyle { nova, royal, pulse, off }

class AppearanceController extends ChangeNotifier {
  EntranceStyle _entrance = EntranceStyle.nova;
  EntranceStyle get entrance => _entrance;

  Future<void> setEntrance(EntranceStyle style) async {
    if (style == _entrance) return;
    _entrance = style;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      'room_entrance_style',
      style.name,
    );
  }

  ThemeMode _mode = ThemeMode.dark;
  ThemeMode get mode => _mode;
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('app_theme_mode');
    final entrance = prefs.getString('room_entrance_style');
    _entrance =
        EntranceStyle.values.where((s) => s.name == entrance).firstOrNull ??
        EntranceStyle.nova;
    _mode =
        ThemeMode.values.where((mode) => mode.name == saved).firstOrNull ??
        ThemeMode.dark;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      'app_theme_mode',
      mode.name,
    );
  }
}

class AppearanceScope extends InheritedNotifier<AppearanceController> {
  const AppearanceScope({
    super.key,
    required AppearanceController controller,
    required super.child,
  }) : super(notifier: controller);
  static AppearanceController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppearanceScope>()?.notifier;
}
