import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/appearance_controller.dart';
import 'package:room_play/core/theme/appearance_settings_screen.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_arrivals.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/arcade_motion.dart';
import 'package:room_play/widgets/arcade_frame.dart';
import 'package:room_play/widgets/entrance_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'appearance_and_motion_test.dart' show pumpThemedScreen;
import 'room_polish_test.dart' show PolishRoomServer, openPolishedRoom;

const _me = AppUser(id: '1', name: 'Ashraf', isMe: true);
const _other = AppUser(
  id: '2',
  name: 'Shaker',
  entranceStyle: 'royal',
  entranceId: 'one',
);
const _third = AppUser(id: '3', name: 'صديق', entranceStyle: 'pulse');

class _LiveServer extends PolishRoomServer {
  bool guest = false;
  @override
  List<Map<String, Object?>> get people => [
    ...super.people,
    if (guest)
      {
        'id': '444444',
        'name': 'Nour',
        'entrance_style': 'royal',
        'entrance_id': 'abc',
      },
  ];
}

void main() {
  testWidgets('banner replay leaves actions live and honors reduced motion', (
    t,
  ) async {
    var taps = 0;
    Future<void> show(int page, {bool reduced = false}) async {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(
              body: Center(
                child: ArcadeFrame(
                  radius: 18,
                  banner: true,
                  replayKey: page,
                  child: SizedBox(
                    width: 290,
                    height: 108,
                    child: Center(
                      child: ArcadeFrame(
                        radius: 999,
                        child: FilledButton(
                          onPressed: () => taps++,
                          child: const Text('Play'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await show(0);
    await t.pump(const Duration(milliseconds: 410));
    expect(t.hasRunningAnimations, isTrue);
    await t.tap(find.text('Play'));
    await t.pumpAndSettle();
    expect(taps, 1);
    await show(1);
    await t.pump(const Duration(milliseconds: 500));
    expect(t.hasRunningAnimations, isTrue);
    await show(2, reduced: true);
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    expect(t.takeException(), isNull);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('entrances preview, replay and persist in $language', (
      t,
    ) async {
      final controller = await pumpThemedScreen(
        t,
        const AppearanceSettingsScreen(),
        language,
        size: const Size(320, 660),
      );
      for (final style in EntranceStyle.values) {
        final choice = find.byKey(ValueKey('entrance-${style.name}'));
        await t.ensureVisible(choice);
        await t.tap(choice);
        await t.pump();
        await t.pump(const Duration(milliseconds: 550));
        expect(controller.entrance, style);
        expect(
          find.byType(EntranceBanner),
          style == EntranceStyle.off ? findsNothing : findsOneWidget,
        );
        await t.pumpAndSettle();
        final saved = AppearanceController();
        await saved.load();
        expect(saved.entrance, style);
        saved.dispose();
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('room poll shows only fresh arrivals in $language', (t) async {
      final server = _LiveServer();
      await openPolishedRoom(t, language, fixture: server);
      final join = server.requests.firstWhere(
        (r) => r.url.path.endsWith('/join'),
      );
      expect(jsonDecode(join.body)['entrance_style'], 'nova');
      expect(find.text('Nour'), findsNothing);
      server.guest = true;
      server.version++;
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      await t.pump(const Duration(milliseconds: 450));
      expect(
        t.widget<EntranceBanner>(find.byType(EntranceBanner)).style,
        EntranceStyle.royal,
      );
      expect(
        find.descendant(
          of: find.byType(EntranceBanner),
          matching: find.text('Nour'),
        ),
        findsOneWidget,
      );
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(EntranceBanner),
          matching: find.text('Nour'),
        ),
        findsNothing,
      );
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'each entrant has their own effect even for simultaneous or rapid joins',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppearanceController();
      addTearDown(settings.dispose);
      var taps = 0;
      Future<void> show(
        List<AppUser> people, {
        bool visible = true,
        bool reduced = false,
        bool self = false,
      }) async {
        await t.pumpWidget(
          AppearanceScope(
            controller: settings,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: Scaffold(
                  body: Stack(
                    alignment: Alignment.center,
                    children: [
                      Center(
                        child: ArcadeAccent(
                          tint: Colors.blue,
                          child: IconButton(
                            onPressed: () => taps++,
                            icon: const Icon(Icons.play_arrow),
                          ),
                        ),
                      ),
                      RoomArrivals(
                        members: people,
                        visible: visible,
                        showSelf: self,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 540));
      }

      await show([_me]);
      expect(find.byType(EntranceBanner), findsNothing);
      await show([_me], self: true);
      expect(find.text('You'), findsOneWidget);
      await t.pumpAndSettle();
      await show([_me, _other, _third]);
      expect(find.text('Shaker'), findsOneWidget);
      expect(
        t.widget<EntranceBanner>(find.byType(EntranceBanner)).style,
        EntranceStyle.royal,
      );
      await t.tap(find.byType(IconButton));
      expect(taps, 1);
      await show([_third, _me, _other]);
      await t.pump(const Duration(milliseconds: 1600));
      await t.pump();
      expect(
        t.widget<EntranceBanner>(find.byType(EntranceBanner)).style,
        EntranceStyle.pulse,
      );
      await t.pumpAndSettle();
      expect(find.byType(EntranceBanner), findsNothing);
      await show([_me, _other, _third]);
      expect(find.byType(EntranceBanner), findsNothing);
      await show([
        _me,
        _third,
        const AppUser(
          id: '2',
          name: 'Shaker',
          entranceId: 'two',
          entranceStyle: 'nova',
        ),
      ]);
      expect(
        t.widget<EntranceBanner>(find.byType(EntranceBanner)).style,
        EntranceStyle.nova,
      );
      await show([_me]);
      await show([_me, _other], visible: false);
      expect(find.byType(EntranceBanner), findsNothing);
      await show([_me, _other]);
      expect(find.text('Shaker'), findsOneWidget);
      await show([_me, _other, _third], reduced: true);
      expect(find.byType(EntranceBanner), findsNothing);
      await settings.setEntrance(EntranceStyle.off);
      await show([_me]);
      await show([
        _me,
        const AppUser(id: '8', name: 'Quiet', entranceStyle: 'off'),
      ]);
      expect(find.byType(EntranceBanner), findsNothing);
      await show([_me, _other]);
      expect(
        t.widget<EntranceBanner>(find.byType(EntranceBanner)).style,
        EntranceStyle.royal,
      );
      await t.pumpWidget(const SizedBox());
    },
  );
}
