import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/locale/locale_controller.dart';
import 'package:room_play/core/theme/app_palette.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/core/theme/appearance_controller.dart';
import 'package:room_play/core/theme/appearance_settings_screen.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/features/messages/messages_screen.dart';
import 'package:room_play/features/moments/moments_screen.dart';
import 'package:room_play/features/profile/profile_screen.dart';
import 'package:room_play/features/rooms/room_reward_burst.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/game_motion.dart';
import 'package:room_play/main.dart';

Future<AppearanceController> pumpThemedScreen(
  WidgetTester t,
  Widget screen,
  String language, {
  ThemeMode mode = ThemeMode.light,
  Size size = const Size(390, 844),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'auth_token': 'token',
    'auth_public_id': '222222',
    'auth_name': 'Ashraf',
    'app_theme_mode': mode.name,
    'app_locale': language,
  });
  final api = ApiClient(
    httpClient: MockClient(
      (request) async => http.Response(
        jsonEncode({
          'data': [],
          'users': [],
          'friends': [],
          'requests': [],
          'invitations': [],
          'conversations': [],
          'posts': [],
          'notifications': [],
          'unread_count': 0,
          'banners': [],
          'offers': [],
          'games': [],
          'categories': [],
          'profile': {
            'id': '222222',
            'name': 'Ashraf',
            'level': 12,
            'is_me': true,
            'friends_count': 3,
            'following_count': 4,
            'followers_count': 5,
            'bio': language == 'ar'
                ? 'أهلًا بالأصدقاء'
                : 'Good games and good company.',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    ),
  );
  final auth = AuthController(api: api);
  await auth.restore();
  final appearance = AppearanceController();
  await appearance.load();
  final locale = LocaleController();
  await locale.load();
  addTearDown(api.close);
  addTearDown(auth.dispose);
  addTearDown(appearance.dispose);
  addTearDown(locale.dispose);
  await t.pumpWidget(
    AuthScope(
      controller: auth,
      child: LocaleScope(
        controller: locale,
        child: AppearanceScope(
          controller: appearance,
          child: ListenableBuilder(
            listenable: appearance,
            builder: (_, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: appearance.mode,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: screen),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return appearance;
}

void main() {
  testWidgets(
    'app root starts in the saved appearance without resetting auth',
    (t) async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'light'});
      final appearance = AppearanceController();
      await appearance.load();
      final locale = LocaleController();
      await locale.load();
      final auth = AuthController();
      await auth.restore();
      addTearDown(appearance.dispose);
      addTearDown(locale.dispose);
      addTearDown(auth.dispose);
      await t.pumpWidget(
        RoomPlayApp(
          localeController: locale,
          authController: auth,
          appearanceController: appearance,
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      await appearance.setMode(ThemeMode.dark);
      await t.pumpAndSettle();
      expect(
        t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(auth.isSignedIn, isFalse);
      await t.pumpWidget(const SizedBox());
    },
  );
  test('appearance defaults to dark and persists all choices', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AppearanceController();
    await a.load();
    expect(a.mode, ThemeMode.dark);
    for (final mode in ThemeMode.values) {
      await a.setMode(mode);
      final restored = AppearanceController();
      await restored.load();
      expect(restored.mode, mode);
      restored.dispose();
    }
    a.dispose();
  });
  for (final language in ['en', 'ar']) {
    testWidgets(
      'appearance settings switch, persist and follow device in $language',
      (t) async {
        final controller = await pumpThemedScreen(
          t,
          const AppearanceSettingsScreen(),
          language,
        );
        expect(
          Theme.of(t.element(find.byType(AppearanceSettingsScreen))).brightness,
          Brightness.light,
        );
        await t.tap(find.byKey(const ValueKey('appearance-dark')));
        await t.pumpAndSettle();
        expect(
          Theme.of(t.element(find.byType(AppearanceSettingsScreen))).brightness,
          Brightness.dark,
        );
        final restored = AppearanceController();
        await restored.load();
        expect(restored.mode, ThemeMode.dark);
        restored.dispose();
        t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await t.tap(find.byKey(const ValueKey('appearance-system')));
        await t.pumpAndSettle();
        expect(controller.mode, ThemeMode.system);
        expect(
          Theme.of(t.element(find.byType(AppearanceSettingsScreen))).brightness,
          Brightness.light,
        );
        t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        await t.pumpAndSettle();
        expect(
          Theme.of(t.element(find.byType(AppearanceSettingsScreen))).brightness,
          Brightness.dark,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    for (final screen in <Widget>[
      HomeScreen(onSeeAllGames: () {}, onVoiceRooms: () {}),
      const MessagesScreen(),
      const ProfileScreen(),
      const MomentsScreen(),
    ]) {
      testWidgets(
        'light ${screen.runtimeType} has readable surfaces in $language',
        (t) async {
          await pumpThemedScreen(
            t,
            screen,
            language,
            size: const Size(360, 740),
          );
          final palette = AppPalette.of(t.element(find.byWidget(screen)));
          expect(palette.bg.computeLuminance(), greaterThan(.85));
          expect(
            (palette.bg.computeLuminance() + .05) /
                (palette.textPrimary.computeLuminance() + .05),
            greaterThan(4.5),
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
  testWidgets('theme switching preserves an active input', (t) async {
    final input = TextEditingController();
    addTearDown(input.dispose);
    final appearance = await pumpThemedScreen(
      t,
      TextField(controller: input),
      'en',
    );
    await t.enterText(find.byType(TextField), 'Keep this draft');
    await appearance.setMode(ThemeMode.dark);
    await t.pumpAndSettle();
    expect(input.text, 'Keep this draft');
    expect(find.text('Keep this draft'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('press feedback is short and keeps the native tap', (t) async {
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PressFeedback(
              child: FilledButton(
                onPressed: () => taps++,
                child: const Text('Play'),
              ),
            ),
          ),
        ),
      ),
    );
    final gesture = await t.startGesture(
      t.getCenter(find.byType(FilledButton)),
    );
    await t.pump(const Duration(milliseconds: 120));
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, .96);
    await gesture.up();
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });
  testWidgets('motion respects reduced-motion and accessible navigation', (
    t,
  ) async {
    for (final accessible in [false, true]) {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: !accessible,
              accessibleNavigation: accessible,
            ),
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  expect(gameMotionDuration(context, 200), Duration.zero);
                  return PressFeedback(
                    glow: true,
                    child: GameArrival(
                      child: GameShimmer(
                        child: FilledButton(
                          onPressed: () {},
                          child: const Text('Play'),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final gesture = await t.startGesture(
        t.getCenter(find.byType(FilledButton)),
      );
      await t.pump();
      expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      await gesture.up();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
  testWidgets(
    'gold celebration paints and finishes without blocking controls',
    (t) async {
      var completed = 0;
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomRewardBurst(amount: 5, onComplete: () => completed++),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const ValueKey('room-reward-burst')), findsOneWidget);
      expect(find.byType(IgnorePointer), findsWidgets);
      await t.pumpAndSettle();
      expect(completed, 1);
      expect(t.takeException(), isNull);
    },
  );
}
