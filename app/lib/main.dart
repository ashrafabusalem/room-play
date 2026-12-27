import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/locale/locale_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance_controller.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_gate.dart';
import 'features/rooms/room_bubble.dart';
import 'features/rooms/room_effect_settings.dart';
import 'features/rooms/room_link_screen.dart';
import 'features/rooms/room_music_player.dart';
import 'features/rooms/room_share_link.dart';
import 'l10n/gen/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFF0E131D),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Load the saved language before the first frame, so the app never flashes
  // the wrong language (or the wrong text direction) on launch.
  final localeController = LocaleController();
  await localeController.load();
  final appearanceController = AppearanceController();
  await appearanceController.load();
  await RoomEffectSettings.instance.load();

  // The session is restored asynchronously; AuthGate holds a blank screen until
  // it resolves rather than flashing the login form at a signed-in user.
  final authController = AuthController();
  unawaited(authController.restore());

  // Tell the API which language to answer in, and keep telling it when the user
  // changes language. Falls back to the device locale when the app is following
  // the system rather than holding an explicit choice.
  void syncApiLanguage() {
    authController.languageCode =
        localeController.locale?.languageCode ??
        PlatformDispatcher.instance.locale.languageCode;
  }

  syncApiLanguage();
  localeController.addListener(syncApiLanguage);

  runApp(
    RoomPlayApp(
      localeController: localeController,
      authController: authController,
      appearanceController: appearanceController,
    ),
  );
}

class RoomPlayApp extends StatefulWidget {
  const RoomPlayApp({
    super.key,
    required this.localeController,
    required this.authController,
    this.appearanceController,
  });

  final LocaleController localeController;
  final AuthController authController;
  final AppearanceController? appearanceController;

  @override
  State<RoomPlayApp> createState() => _RoomPlayAppState();
}

class _RoomPlayAppState extends State<RoomPlayApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final _appearance =
      widget.appearanceController ?? AppearanceController();

  @override
  void dispose() {
    if (widget.appearanceController == null) _appearance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppearanceScope(
      controller: _appearance,
      child: LocaleScope(
        controller: widget.localeController,
        child: AuthScope(
          controller: widget.authController,
          child: ListenableBuilder(
            listenable: Listenable.merge([
              widget.localeController,
              widget.authController,
              _appearance,
            ]),
            builder: (context, _) => MaterialApp(
              navigatorKey: _navigatorKey,
              navigatorObservers: [
                roomMusicRouteObserver,
                roomBubbleRouteObserver,
              ],
              builder: (context, child) =>
                  AnnotatedRegion<SystemUiOverlayStyle>(
                    value: Theme.of(context).brightness == Brightness.light
                        ? SystemUiOverlayStyle.dark.copyWith(
                            statusBarColor: Colors.transparent,
                            systemNavigationBarColor: Theme.of(context)
                                .scaffoldBackgroundColor,
                          )
                        : SystemUiOverlayStyle.light.copyWith(
                            statusBarColor: Colors.transparent,
                            systemNavigationBarColor: Theme.of(context)
                                .scaffoldBackgroundColor,
                          ),
                    child: RoomBubbleHost(
                      navigatorKey: _navigatorKey,
                      child: child!,
                    ),
                  ),
              title: 'Room Play',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              themeMode: _appearance.mode,
              darkTheme: AppTheme.dark,
              // null locale = follow the device. Flutter resolves RTL from the
              // locale itself, so Arabic flips the whole layout with no extra
              // work.
              locale: widget.localeController.locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              onGenerateInitialRoutes: (routeName) {
                final roomId = RoomShareLink.roomIdFromRoute(routeName);
                return [
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: '/'),
                    builder: (_) => const AuthGate(),
                  ),
                  if (roomId != null)
                    MaterialPageRoute<void>(
                      settings: RouteSettings(name: '/r/$roomId'),
                      builder: (_) => RoomLinkScreen(roomId: roomId),
                    ),
                ];
              },
              onGenerateRoute: (settings) {
                final roomId = RoomShareLink.roomIdFromRoute(settings.name);
                if (roomId == null) return null;
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => RoomLinkScreen(roomId: roomId),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
