import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_pin_dialog.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'protected room prompts before entry in ${locale.languageCode}',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token',
          'auth_public_id': '222222',
          'room_welcome_seen_222222_123456': true,
        });
        final host = {'id': '111111', 'name': 'Owner', 'is_host': true};
        final guest = {'id': '222222', 'name': 'Guest'};
        var room = <String, dynamic>{
          'id': '123456',
          'name': 'Private room',
          'host': host,
          'requires_pin': true,
          'member_count': 1,
          'members': [host],
          'seats': [
            for (var i = 1; i <= 10; i++) {'position': i, 'user': null},
          ],
        };
        final pins = <String?>[];
        final api = ApiClient(
          httpClient: MockClient((request) async {
            expect(
              request.url.path.endsWith('/pin'),
              isFalse,
              reason: 'Visitors must never fetch the current room PIN',
            );
            if (request.url.path.endsWith('/join')) {
              final pin = jsonDecode(request.body)['pin'] as String?;
              pins.add(pin);
              if (pin != '012345') {
                return http.Response(
                  jsonEncode({
                    'message': 'Invalid room PIN',
                    'errors': {
                      'pin': ['Invalid room PIN'],
                    },
                  }),
                  422,
                  headers: {'content-type': 'application/json'},
                );
              }
              room = {
                ...room,
                'member_count': 2,
                'members': [host, guest],
              };
              return http.Response(jsonEncode({'room': room}), 200);
            }
            if (request.url.path == '/api/favorite-rooms') {
              return http.Response(jsonEncode({'data': []}), 200);
            }
            if (request.url.path.endsWith('/messages')) {
              return http.Response(jsonEncode({'messages': []}), 200);
            }
            return http.Response(jsonEncode({'room': room}), 200);
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        await t.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => RoomScreen(
                            room: Room.fromJson(room, currentUserId: '222222'),
                          ),
                        ),
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        expect(find.text(l.roomPinEntryTitle), findsOneWidget);
        expect(find.byKey(const ValueKey('room-pin-entry')), findsOneWidget);
        expect(pins, isEmpty);
        await t.enterText(
          find.byKey(const ValueKey('room-pin-entry')),
          '000000',
        );
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomPinEnter));
        await t.pumpAndSettle();
        expect(pins, ['000000']);
        expect(find.byKey(const ValueKey('room-pin-entry')), findsOneWidget);
        await t.enterText(
          find.byKey(const ValueKey('room-pin-entry')),
          '012345',
        );
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomPinEnter));
        await t.pumpAndSettle();
        expect(pins, ['000000', '012345']);
        expect(find.byKey(const ValueKey('room-pin-entry')), findsNothing);
        expect(find.byType(RoomScreen), findsOneWidget);
        expect(find.byTooltip(l.roomControlMore), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  for (final moderator in [false, true]) {
    testWidgets(
      'owner or moderator sees current PIN below the field: $moderator',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final currentId = moderator ? '222222' : '111111';
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token',
          'auth_public_id': currentId,
          'room_welcome_seen_${currentId}_123456': true,
        });
        final host = {'id': '111111', 'name': 'Owner', 'is_host': true};
        final mod = {'id': '222222', 'name': 'Moderator', 'is_moderator': true};
        String? storedPin;
        var privateReads = 0;
        var room = <String, dynamic>{
          'id': '123456',
          'name': 'My room',
          'host': host,
          'requires_pin': false,
          'member_count': moderator ? 2 : 1,
          'members': [host, if (moderator) mod],
          'seats': [
            for (var i = 1; i <= 10; i++) {'position': i, 'user': null},
          ],
        };
        final updates = <String?>[];
        final api = ApiClient(
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('/pin') && request.method == 'GET') {
              privateReads++;
              return http.Response(
                jsonEncode({
                  'pin': storedPin,
                  'requires_pin': storedPin != null,
                  'needs_reset': false,
                }),
                200,
              );
            }
            if (request.url.path.endsWith('/pin') &&
                request.method == 'PATCH') {
              final pin = jsonDecode(request.body)['pin'] as String?;
              updates.add(pin);
              storedPin = pin;
              room = {...room, 'requires_pin': pin != null};
            }
            if (request.url.path == '/api/favorite-rooms') {
              return http.Response(jsonEncode({'data': []}), 200);
            }
            if (request.url.path.endsWith('/messages')) {
              return http.Response(jsonEncode({'messages': []}), 200);
            }
            return http.Response(jsonEncode({'room': room}), 200);
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        await t.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              theme: AppTheme.dark,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RoomScreen(
                room: Room.fromJson(room, currentUserId: currentId),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        await t.tap(find.byTooltip(l.roomControlMore));
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomPinSettings));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('room-pin-manage')), findsOneWidget);
        await t.enterText(
          find.byKey(const ValueKey('room-pin-manage')),
          '012345',
        );
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomPinSet));
        await t.pumpAndSettle();
        expect(updates, ['012345']);
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip(l.roomControlMore));
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomPinSettings));
        await t.pumpAndSettle();
        expect(find.text(l.roomPinProtected), findsNothing);
        expect(find.text(l.roomPinRemove), findsOneWidget);
        final current = find.byKey(const ValueKey('room-pin-current'));
        expect(current, findsOneWidget);
        final value = find.descendant(
          of: current,
          matching: find.byType(SelectableText),
        );
        expect(t.widget<SelectableText>(value).data, '012345');
        expect(
          t.getTopLeft(current).dy,
          greaterThan(
            t.getTopLeft(find.byKey(const ValueKey('room-pin-manage'))).dy,
          ),
        );
        expect(privateReads, 2);
        await t.tap(find.text(l.roomPinRemove));
        await t.pumpAndSettle();
        expect(updates, ['012345', null]);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  for (final language in ['en', 'ar']) {
    testWidgets(
      'PIN read failure retries and legacy PIN explains reset: $language',
      (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var reads = 0;
        var legacy = false;
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            theme: language == 'ar' ? AppTheme.light : AppTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showRoomPinDialog(
                    context,
                    management: true,
                    protected: true,
                    loadCurrentPin: () async {
                      reads++;
                      if (reads == 1) throw StateError('unavailable');
                      return RoomPinDetails(
                        pin: legacy ? null : '012345',
                        requiresPin: true,
                        needsReset: legacy,
                      );
                    },
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(AlertDialog)));
        expect(find.text(l.roomPinLoadFailed), findsOneWidget);
        expect(find.byKey(const ValueKey('room-pin-current')), findsNothing);
        await t.ensureVisible(find.text(l.roomPinRetry));
        await t.tap(find.text(l.roomPinRetry));
        await t.pumpAndSettle();
        final value = find.byType(SelectableText);
        expect(t.widget<SelectableText>(value).data, '012345');
        expect(
          t.widget<SelectableText>(value).textDirection,
          TextDirection.ltr,
        );
        expect(
          t
              .widget<TextField>(find.byKey(const ValueKey('room-pin-manage')))
              .controller!
              .text,
          isEmpty,
        );
        expect(t.takeException(), isNull);
        await t.tap(find.text(l.commonCancel));
        await t.pumpAndSettle();
        legacy = true;
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        expect(find.text(l.roomPinNeedsReset), findsOneWidget);
        expect(find.byType(SelectableText), findsNothing);
        expect(reads, 3);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
