import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/rooms/room_settings_sheet.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

class SettingsServer {
  bool fail = false;
  Completer<void>? saveGate;
  Completer<void>? countryGate;
  int saves = 0;
  Map<String, dynamic>? saved;
  Map<String, dynamic> room = {
    'id': '123456',
    'name': 'Studio lounge',
    'language': 'EN',
    'tag': 'chatting',
    'description': 'A place for friends.',
    'room_type': 'normal',
    'country_code': 'JO',
    'host': {'id': '111111', 'name': 'Ashraf', 'is_host': true},
    'members': [],
    'seats': [
      for (var i = 1; i <= 10; i++) {'position': i, 'user': null},
    ],
  };
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path.endsWith('/room-countries')) {
      await countryGate?.future;
      return http.Response(
        jsonEncode({
          'countries': [
            {'code': 'JO', 'name_en': 'Jordan', 'name_ar': 'الأردن'},
            {
              'code': 'AE',
              'name_en': 'United Arab Emirates',
              'name_ar': 'الإمارات العربية المتحدة',
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (request.url.path.endsWith('/settings')) {
      saves++;
      saved = jsonDecode(request.body) as Map<String, dynamic>;
      await saveGate?.future;
      if (fail) {
        return http.Response(jsonEncode({'message': 'Server error'}), 500);
      }
      room = {
        ...room,
        ...saved!,
        'seats': [
          for (var i = 1; i <= (saved!['seat_count'] as int); i++)
            {'position': i, 'user': null},
        ],
      };
    }
    return http.Response(jsonEncode({'room': room}), 200);
  }
}

Future<SettingsServer> openSettings(
  WidgetTester t, {
  String language = 'en',
  bool light = false,
  double width = 320,
  SettingsServer? fixture,
  bool settle = true,
  Future<Room> Function(BuildContext, String)? action,
}) async {
  t.view.physicalSize = Size(width, 720);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final server = fixture ?? SettingsServer();
  final api = ApiClient(httpClient: MockClient(server.respond));
  addTearDown(api.close);
  final rooms = RoomRepository(api, currentUserId: '111111');
  await t.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      theme: light ? AppTheme.light : AppTheme.dark,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            child: const Text('Open'),
            onPressed: () => showRoomSettingsSheet(
              context,
              room: Room.fromJson(server.room, currentUserId: '111111'),
              rooms: rooms,
              onSaved: (_) {},
              onAction: (name) async => action == null
                  ? Room.fromJson(server.room)
                  : action(context, name),
            ),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('Open'));
  if (settle) {
    await t.pumpAndSettle();
  } else {
    await t.pump(const Duration(milliseconds: 400));
  }
  return server;
}

void main() {
  testWidgets('nested action failure stays visible and preserves the draft', (
    t,
  ) async {
    await openSettings(
      t,
      action: (_, _) async => throw StateError('unavailable'),
    );
    await t.enterText(
      find.byKey(const ValueKey('room-settings-name')),
      'Keep my changes',
    );
    await t.tap(find.byKey(const ValueKey('room-settings-tab-access')));
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(RoomSettingsSheet)));
    await t.tap(find.text(l.roomPinSettings));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('room-settings-error')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('room-settings-tab-details')));
    await t.pumpAndSettle();
    expect(
      t
          .widget<TextFormField>(
            find.byKey(const ValueKey('room-settings-name')),
          )
          .controller!
          .text,
      'Keep my changes',
    );
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets(
        'settings preserve draft across tabs and nested panels $language light=$light',
        (t) async {
          String? openedAction;
          final server = await openSettings(
            t,
            language: language,
            light: light,
            action: (context, action) async {
              openedAction = action;
              await showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: Text(action),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Return'),
                    ),
                  ],
                ),
              );
              return Room.fromJson(SettingsServer().room);
            },
          );
          final l = AppLocalizations.of(
            t.element(find.byType(RoomSettingsSheet)),
          );
          expect(
            t.getSize(find.byKey(const ValueKey('room-settings-sheet'))).width,
            320,
          );
          expect(
            t
                .widget<FilledButton>(
                  find.byKey(const ValueKey('room-settings-save')),
                )
                .onPressed,
            isNull,
          );
          await t.enterText(
            find.byKey(const ValueKey('room-settings-name')),
            'Courtroom friends',
          );
          await t.tap(find.byKey(const ValueKey('room-settings-tab-layout')));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-type-courtroom')));
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('room-seat-count-4')), findsNothing);
          await t.ensureVisible(
            find.byKey(const ValueKey('room-seat-count-6')),
          );
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-seat-count-6')));
          await t.tap(find.byKey(const ValueKey('room-settings-tab-access')));
          await t.pumpAndSettle();
          await t.tap(find.text(l.roomPinSettings));
          await t.pumpAndSettle();
          expect(openedAction, 'pin');
          await t.tap(find.text('Return'));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-settings-tab-details')));
          await t.pumpAndSettle();
          expect(
            t
                .widget<TextFormField>(
                  find.byKey(const ValueKey('room-settings-name')),
                )
                .controller!
                .text,
            'Courtroom friends',
          );
          t.view.viewInsets = const FakeViewPadding(bottom: 280);
          await t.pumpAndSettle();
          expect(
            t
                .getBottomRight(
                  find.byKey(const ValueKey('room-settings-save')),
                )
                .dy,
            lessThan(440),
          );
          expect(t.takeException(), isNull);
          t.view.viewInsets = FakeViewPadding.zero;
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-settings-save')));
          await t.pumpAndSettle();
          expect(server.saved!['name'], 'Courtroom friends');
          expect(server.saved!['room_type'], 'courtroom');
          expect(server.saved!['seat_count'], 6);
          expect(find.byType(RoomSettingsSheet), findsNothing);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
    testWidgets(
      'failed save keeps changes and retries once without duplicate saves $language',
      (t) async {
        final server = SettingsServer()..fail = true;
        await openSettings(t, language: language, fixture: server);
        await t.enterText(
          find.byKey(const ValueKey('room-settings-name')),
          'Updated room',
        );
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-settings-save')));
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('room-settings-error')),
          findsOneWidget,
        );
        expect(
          t
              .widget<TextFormField>(
                find.byKey(const ValueKey('room-settings-name')),
              )
              .controller!
              .text,
          'Updated room',
        );
        expect(server.saves, 1);
        server.fail = false;
        server.saveGate = Completer<void>();
        await t.tap(find.byKey(const ValueKey('room-settings-save')));
        await t.pump();
        expect(
          t
              .widget<FilledButton>(
                find.byKey(const ValueKey('room-settings-save')),
              )
              .onPressed,
          isNull,
        );
        server.saveGate!.complete();
        await t.pumpAndSettle();
        expect(server.saves, 2);
        expect(find.byType(RoomSettingsSheet), findsNothing);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('settings open while countries are still loading', (t) async {
    final server = SettingsServer()..countryGate = Completer<void>();
    // Avoid pumpAndSettle while the country progress indicator is active.
    await openSettings(t, fixture: server, settle: false);
    expect(find.byType(RoomSettingsSheet), findsOneWidget);
    server.countryGate!.complete();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
