import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_animal_effect.dart';
import 'package:room_play/features/rooms/room_effect_settings.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dragon_gift_test.dart' show flushDragonFrame;
import 'room_polish_test.dart' show PolishRoomServer, openPolishedRoom;

class _GiftServer extends PolishRoomServer {
  final gifts = <(String, String, String)>[];

  @override
  Future<http.Response> respond(http.Request request) async {
    if (!request.url.path.endsWith('/messages')) return super.respond(request);
    return http.Response(
      jsonEncode({
        'messages': [
          for (final (id, name, animation) in gifts)
            {
              'id': id,
              'type': 'gift',
              'sender': people.last,
              'text': name,
              'gift': {
                'emoji': '🎁',
                'animation': animation,
                'name_en': name,
                'name_ar': name,
                'recipient_id': '222222',
                'recipient_name': 'Me',
                'price': 500,
              },
            },
        ],
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  final lion = find.byKey(const ValueKey('room-lion-animation'));
  final whale = find.byKey(const ValueKey('room-whale-animation'));
  final banner = find.byKey(const ValueKey('room-gift-banner'));

  Future<void> enableAll() async {
    for (final key in RoomEffectSettings.keys) {
      await RoomEffectSettings.instance.set(key, true);
    }
  }

  testWidgets('a second gift waits instead of cutting off the first', (
    t,
  ) async {
    final server = _GiftServer();
    await openPolishedRoom(t, 'en', fixture: server);
    server.gifts.addAll([('901', 'Lion', 'lion'), ('902', 'Whale', 'whale')]);
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(milliseconds: 500));
    expect(lion, findsOneWidget);
    expect(whale, findsNothing);
    expect(banner, findsOneWidget);
    expect(find.text('sent Lion to Me'), findsOneWidget);
    // The clip decodes in real time, so let it keep up with the test's clock.
    var played = 0;
    while (played < 8000 && lion.evaluate().isNotEmpty) {
      expect(whale, findsNothing);
      await flushDragonFrame(t);
      await t.pump(const Duration(milliseconds: 100));
      played += 100;
    }
    await t.pump();
    expect(played, greaterThan(3500), reason: 'the lion was cut off');
    expect(lion, findsNothing);
    expect(whale, findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pump();
    expect(banner, findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('each effect can be switched off and stays off', (t) async {
    addTearDown(enableAll);
    final server = _GiftServer();
    await openPolishedRoom(t, 'en', fixture: server);
    await t.tap(find.byKey(const ValueKey('room-tools-button')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('room-effect-settings-button')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('room-effect-gifts')));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('room_effect_gifts'), isFalse);
    Navigator.of(t.element(find.byKey(const ValueKey('room-effect-gifts'))))
        .pop();
    await t.pumpAndSettle();
    server.gifts.add(('901', 'Lion', 'lion'));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(milliseconds: 500));
    expect(lion, findsNothing);
    expect(banner, findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await RoomEffectSettings.instance.set('banners', false);
    server.gifts.add(('902', 'Whale', 'whale'));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(milliseconds: 500));
    expect(whale, findsNothing);
    expect(find.byType(AnimalEffect), findsNothing);
    expect(banner, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  for (final language in ['en', 'ar']) {
    testWidgets('mic and reactions appear only on a seat $language', (t) async {
      final server = await openPolishedRoom(t, language);
      final mic = find.byKey(const ValueKey('room-mic-toggle'));
      final react = find.byKey(const ValueKey('room-reaction-button'));
      expect(mic, findsOneWidget);
      expect(react, findsOneWidget);
      await t.tap(mic);
      await t.pumpAndSettle();
      expect(
        server.requests.where((r) => r.url.path.endsWith('/microphone')),
        hasLength(1),
      );
      await t.tap(find.byKey(const ValueKey('room-seat-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-member-leave-seat')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-leave-seat-open')));
      await t.pumpAndSettle();
      expect(server.seated, isFalse);
      expect(mic, findsNothing);
      expect(react, findsNothing);
      for (final key in ['tools-button', 'open-gifts', 'messages-button']) {
        expect(find.byKey(ValueKey('room-$key')), findsOneWidget);
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a moderator can keep the seat, a member is not offered it', (
    t,
  ) async {
    for (final manager in [true, false]) {
      final server = await openPolishedRoom(
        t,
        'en',
        manager: manager,
        fixture: PolishRoomServer(),
      );
      await t.tap(find.byKey(const ValueKey('room-seat-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-member-leave-seat')));
      await t.pumpAndSettle();
      final reserve = find.byKey(const ValueKey('room-leave-seat-reserve'));
      expect(reserve, manager ? findsOneWidget : findsNothing);
      if (manager) {
        await t.tap(reserve);
        await t.pumpAndSettle();
        expect(
          server.requests.where((r) => r.method == 'DELETE').single.url.query,
          'reserve=1',
        );
      }
      await t.pumpWidget(const SizedBox());
    }
  });

  for (final withMessages in [true, false]) {
    testWidgets('a tap above the keyboard closes it, messages=$withMessages', (
      t,
    ) async {
      final server = _GiftServer();
      if (withMessages) server.gifts.add(('901', 'Lion', 'lion'));
      await openPolishedRoom(t, 'en', fixture: server);
      await t.pump(const Duration(seconds: 5));
      final field = find.byKey(const ValueKey('room-chat-composer'));
      await t.tap(field);
      await t.pump();
      t.view.viewInsets = const FakeViewPadding(bottom: 250);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      final focus = t.widget<TextField>(field).focusNode!;
      expect(focus.hasFocus, isTrue);
      expect(find.byKey(const ValueKey('room-tools-button')), findsNothing);
      final panel = find.byKey(const ValueKey('room-chat-panel'));
      await t.tapAt(t.getCenter(panel));
      await t.pump();
      expect(focus.hasFocus, isFalse);
      t.view.viewInsets = FakeViewPadding.zero;
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('room-tools-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('room-seat-1')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }

  for (final type in ['normal', 'wedding', 'cinema']) {
    for (final language in ['en', 'ar']) {
      testWidgets('reserved seat says for whom, $type $language', (t) async {
        t.view.physicalSize = const Size(360, 740);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RoomScreen(
              room: Room.fromJson({
                'id': '123456',
                'name': 'Party',
                'room_type': type,
                'seats': [
                  for (var i = 1; i <= 10; i++)
                    {
                      'position': i,
                      'is_locked': i == 4,
                      if (i == 4)
                        'reserved_for': {'id': '222222', 'name': 'Shaker'},
                    },
                ],
              }),
            ),
          ),
        );
        await t.pump(const Duration(seconds: 1));
        expect(
          find.text(language == 'ar' ? 'محجوز' : 'Reserved'),
          findsOneWidget,
        );
        expect(find.text('Shaker'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(milliseconds: 500));
      });
    }
  }

  test('older servers without levels or reservations still parse', () {
    final room = Room.fromJson({
      'id': '123456',
      'seats': [
        {'position': 1, 'is_locked': true},
      ],
    });
    expect(room.level, isNull);
    expect(room.seats.single.reservedForId, isNull);
    final level = RoomLevel.fromJson({
      'number': 2,
      'gold': 1250,
      'from': 500,
      'next': 2000,
    });
    expect(level.progress, .5);
  });
}
