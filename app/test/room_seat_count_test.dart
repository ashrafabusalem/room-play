import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/mock_data.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/create/create_room_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_seat_count_selector.dart';
import 'package:room_play/features/rooms/room_seat_layout.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Future<void> _app(
  WidgetTester t,
  String language,
  Widget home,
  Future<http.Response> Function(http.Request) handler,
) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'auth_token': 'token',
    'auth_public_id': '111111',
    'room_welcome_seen_111111_123456': true,
  });
  final api = ApiClient(httpClient: MockClient(handler));
  final auth = AuthController(api: api);
  await auth.restore();
  addTearDown(auth.dispose);
  addTearDown(api.close);
  await t.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('create room sends selected seat count in $language', (
      t,
    ) async {
      Map<String, dynamic>? submitted;
      Room? created;
      await _app(
        t,
        language,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                created = await Navigator.push<Room>(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
        (request) async {
          if (request.method == 'POST' && request.url.path == '/api/rooms') {
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return _json({
              'room': {
                'id': '123456',
                'name': 'Test room',
                'seats': [
                  for (var i = 1; i <= submitted!['seat_count']; i++)
                    {'position': i},
                ],
              },
            }, 201);
          }
          return _json({'countries': []});
        },
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(CreateRoomScreen)));
      expect(
        t
            .widget<ChoiceChip>(
              find.byKey(const ValueKey('room-seat-count-10')),
            )
            .selected,
        isTrue,
      );
      await t.enterText(find.byType(TextFormField).first, 'Test room');
      await t.ensureVisible(find.byKey(const ValueKey('room-seat-count-6')));
      await t.tap(find.byKey(const ValueKey('room-seat-count-6')));
      await t.pumpAndSettle();
      expect(
        t
            .widget<ChoiceChip>(find.byKey(const ValueKey('room-seat-count-6')))
            .selected,
        isTrue,
      );
      await t.scrollUntilVisible(
        find.text(l.createRoomSubmit),
        160,
        scrollable: find
            .descendant(
              of: find.byType(CreateRoomScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.tap(find.text(l.createRoomSubmit));
      await t.pumpAndSettle();
      expect(submitted?['seat_count'], 6);
      expect(created?.seats.length, 6);
      expect(find.byType(CreateRoomScreen), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    for (final fail in [false, true]) {
      testWidgets('room settings seat resize in $language failure=$fail', (
        t,
      ) async {
        final host = {'id': '111111', 'name': 'Owner', 'is_host': true};
        final guest = {'id': '222222', 'name': 'Guest'};
        var room = <String, dynamic>{
          'id': '123456',
          'name': 'My room',
          'language': 'EN',
          'tag': 'chatting',
          'host': host,
          'members': [host, guest],
          'state_version': 1,
          'seats': [
            for (var i = 1; i <= 10; i++)
              {'position': i, 'user': i == 10 ? guest : null},
          ],
        };
        final updates = <int>[];
        await _app(
          t,
          language,
          RoomScreen(room: Room.fromJson(room, currentUserId: '111111')),
          (request) async {
            if (request.url.path.endsWith('/settings') &&
                request.method == 'PATCH') {
              final count = jsonDecode(request.body)['seat_count'] as int;
              updates.add(count);
              if (fail) return _json({'message': 'Server error'}, 500);
              room = {
                ...room,
                'state_version': 2,
                'seats': [
                  for (var i = 1; i <= count; i++)
                    {'position': i, 'user': null},
                ],
              };
            }
            if (request.url.path == '/api/favorite-rooms') {
              return _json({'data': []});
            }
            if (request.url.path.endsWith('/messages')) {
              return _json({'messages': []});
            }
            return _json({'room': room, 'countries': [], 'games': []});
          },
        );
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        Future<void> settings() async {
          await t.tap(find.byTooltip(l.roomControlMore));
          await t.pumpAndSettle();
          await t.tap(find.text(l.roomSettingsTitle));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-settings-tab-layout')));
          await t.pumpAndSettle();
        }

        await settings();
        for (final count in RoomSeatCountSelector.choices) {
          expect(
            find.byKey(ValueKey('room-seat-count-$count')),
            findsOneWidget,
          );
        }
        await t.ensureVisible(find.byKey(const ValueKey('room-seat-count-4')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-seat-count-4')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-settings-save')));
        await t.pumpAndSettle();
        expect(updates, [4]);
        expect(
          find.byKey(const ValueKey('room-seat-10')),
          fail ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const ValueKey('room-waiting-222222')),
          fail ? findsNothing : findsOneWidget,
        );
        if (fail) {
          expect(find.text(l.errorNetwork), findsOneWidget);
          expect(
            find.byKey(const ValueKey('room-settings-sheet')),
            findsOneWidget,
          );
          await t.tap(find.text(l.commonCancel));
          await t.pumpAndSettle();
        }
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
        await settings();
        expect(
          find.descendant(
            of: find.byKey(ValueKey('room-seat-count-${fail ? 10 : 4}')),
            matching: find.byIcon(Icons.check_circle_rounded),
          ),
          findsOneWidget,
        );
        await t.ensureVisible(find.byKey(const ValueKey('room-seat-count-8')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-seat-count-8')));
        await t.pumpAndSettle();
        await t.tap(find.text(l.commonCancel));
        await t.pumpAndSettle();
        expect(updates, [4]);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }

    for (final count in RoomSeatCountSelector.choices) {
      testWidgets('$count seats fit above expanded chat in $language', (
        t,
      ) async {
        t.view.physicalSize = const Size(360, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final room = MockRepository().rooms()[1];
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RoomScreen(
              room: room.copyWith(seats: room.seats.take(count).toList()),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(
          t.getTopLeft(find.byKey(const ValueKey('room-header'))).dy,
          lessThanOrEqualTo(2),
        );
        final waiting = find.byKey(const ValueKey('room-waiting-strip'));
        final chat = find.byKey(const ValueKey('room-chat-panel'));
        expect(
          t.getTopLeft(chat).dy - t.getBottomLeft(waiting).dy,
          inInclusiveRange(0, 8),
        );
        final yPositions = <double>{
          for (var i = 1; i <= count; i++)
            t.getCenter(find.byKey(ValueKey('room-seat-$i'))).dy,
        };
        expect(yPositions.length, roomSeatRows(count));
        final firstY = t
            .getCenter(find.byKey(const ValueKey('room-seat-1')))
            .dy;
        expect(
          [
            for (var i = 1; i <= count; i++)
              if (t.getCenter(find.byKey(ValueKey('room-seat-$i'))).dy ==
                  firstY)
                i,
          ].length,
          roomSeatColumns(count),
        );
        await t.tap(find.byKey(const ValueKey('room-chat-expand-toggle')));
        await t.pumpAndSettle();
        for (var i = 1; i <= count; i++) {
          expect(find.byKey(ValueKey('room-seat-$i')), findsOneWidget);
        }
        expect(find.byKey(ValueKey('room-seat-${count + 1}')), findsNothing);
        expect(
          t.getBottomLeft(find.byKey(const ValueKey('room-seat-grid'))).dy,
          lessThanOrEqualTo(
            t.getTopLeft(find.byKey(const ValueKey('room-waiting-strip'))).dy,
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
