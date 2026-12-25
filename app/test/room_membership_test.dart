import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/rooms_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_bubble.dart';
import 'package:room_play/features/rooms/room_music_player.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/avatar.dart';

void main() {
  for (final host in [true, false]) {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      testWidgets(
        '${host ? 'host' : 'member'} ${locale.languageCode} enters audience; confirmed leave updates cards; failures retain screen',
        (t) async {
          t.view.physicalSize = const Size(390, 844);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final me = host ? '111111' : '222222';
          SharedPreferences.setMockInitialValues({
            'auth_token': 'token',
            'auth_public_id': me,
            'room_welcome_seen_${me}_123456': true,
          });
          final people = [
            {'id': '111111', 'name': 'Ashraf', 'is_host': true},
            {'id': '222222', 'name': 'Shaker'},
            {'id': '333333', 'name': 'Zafer'},
          ];
          var room = <String, dynamic>{
            'id': '123456',
            'name': 'Room',
            'host': people.first,
            'member_count': 3,
            'is_group_member': true,
            'members': people,
            'state_version': 1,
            'seats': [
              for (var i = 1; i <= 9; i++)
                {
                  'position': i,
                  'user': i == 1
                      ? people.firstWhere((p) => p['id'] == me)
                      : null,
                },
            ],
          };
          var leaves = 0;
          var groupLeaves = 0;
          var joins = 0;
          var favoriteDeletes = 0;
          var favoriteAdds = 0;
          var seatRequests = 0;
          var roomShows = 0;
          final api = ApiClient(
            httpClient: MockClient((r) async {
              var status = 200;
              Object response = {'messages': []};
              if (r.url.path == '/api/rooms' ||
                  r.url.path == '/api/favorite-rooms') {
                response = {
                  'data': [room],
                };
              } else if (r.url.path.endsWith('/join')) {
                joins++;
                expect(jsonDecode(r.body)['as_audience'], joins == 1);
                room = {
                  ...room,
                  'state_version': 2,
                  'seats': [
                    for (var i = 1; i <= 9; i++) {'position': i, 'user': null},
                  ],
                };
                response = {'room': room};
              } else if (r.url.path.endsWith('/favorite')) {
                if (r.method == 'DELETE') favoriteDeletes++;
                if (r.method == 'PUT') favoriteAdds++;
                response = {'saved': false};
              } else if (r.url.path.endsWith('/leave') ||
                  (r.url.path.endsWith('/group-membership') &&
                      r.method == 'DELETE')) {
                if (r.url.path.endsWith('/group-membership')) groupLeaves++;
                leaves++;
                if (leaves == 1) {
                  status = 500;
                  response = {'message': 'test failure'};
                } else {
                  room = {
                    ...room,
                    'state_version': 3,
                    'member_count': 2,
                    'members': people.where((p) => p['id'] != me).toList(),
                    'is_group_member': true,
                  };
                  response = {'room': room};
                }
              } else if (r.url.path.contains('/seats/')) {
                seatRequests++;
                response = {'room': room};
              } else if (r.url.path == '/api/rooms/123456') {
                roomShows++;
                response = {'room': room};
              }
              return http.Response(
                jsonEncode(response),
                status,
                headers: {'content-type': 'application/json'},
              );
            }),
          );
          final auth = AuthController(api: api);
          await auth.restore();
          addTearDown(auth.dispose);
          final navigatorKey = GlobalKey<NavigatorState>();
          await t.pumpWidget(
            AuthScope(
              controller: auth,
              child: MaterialApp(
                navigatorKey: navigatorKey,
                navigatorObservers: [
                  roomMusicRouteObserver,
                  roomBubbleRouteObserver,
                ],
                builder: (context, child) =>
                    RoomBubbleHost(navigatorKey: navigatorKey, child: child!),
                theme: AppTheme.dark,
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(body: RoomsScreen()),
              ),
            ),
          );
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-open-123456')));
          await t.pumpAndSettle();
          expect(joins, 1);
          final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
          if (host) {
            await t.tap(find.byTooltip(l.roomControlMore));
            await t.pumpAndSettle();
            await t.tap(find.text(l.roomSettingsTitle));
            await t.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('room-settings-sheet')),
              findsOneWidget,
            );
            expect(find.text(l.roomSettingsDetails), findsOneWidget);
            expect(
              find.byKey(const ValueKey('room-settings-save')),
              findsOneWidget,
            );
            t.view.viewInsets = const FakeViewPadding(bottom: 300);
            await t.pumpAndSettle();
            expect(
              t
                  .getBottomRight(
                    find.byKey(const ValueKey('room-settings-save')),
                  )
                  .dy,
              lessThan(544),
            );
            t.view.viewInsets = FakeViewPadding.zero;
            await t.pumpAndSettle();
            expect(t.takeException(), isNull);
            Navigator.of(
              t.element(find.byKey(const ValueKey('room-settings-sheet'))),
            ).pop();
            await t.pumpAndSettle();
          }
          final chatBeforeMusic = t
              .getSize(find.byKey(const ValueKey('room-chat-panel')))
              .height;
          for (final panel in [l.roomControlMore, l.roomCelebrationsTitle]) {
            final composer = t.widget<TextField>(
              find.byKey(const ValueKey('room-chat-composer')),
            );
            composer.focusNode!.requestFocus();
            await t.pump();
            await t.tap(
              panel == l.roomControlMore
                  ? find.byTooltip(panel)
                  : find.text(panel),
            );
            await t.pumpAndSettle();
            t.view.viewInsets = const FakeViewPadding(bottom: 300);
            await t.pumpAndSettle();
            expect(
              t
                  .getSize(
                    find.byKey(
                      const ValueKey('room-chat-panel'),
                      skipOffstage: false,
                    ),
                  )
                  .height,
              lessThanOrEqualTo(chatBeforeMusic),
            );
            Navigator.of(t.element(find.byType(RoomScreen))).pop();
            await t.pumpAndSettle();
            expect(composer.focusNode!.hasFocus, isFalse);
            expect(
              t.getSize(find.byKey(const ValueKey('room-chat-panel'))).height,
              lessThanOrEqualTo(chatBeforeMusic),
            );
            t.view.viewInsets = FakeViewPadding.zero;
            await t.pumpAndSettle();
          }
          await t.tap(find.byKey(const ValueKey('room-music-button')));
          await t.pumpAndSettle();
          expect(find.text(l.roomMusicTitle), findsOneWidget);
          if (host) {
            expect(find.text(l.roomMusicLibrary), findsOneWidget);
            await t.tap(find.text(l.roomMusicYouTube));
            await t.pumpAndSettle();
            await t.tap(find.byKey(const ValueKey('room-music-youtube-link')));
            await t.pumpAndSettle();
            t.view.viewInsets = const FakeViewPadding(bottom: 300);
            await t.pumpAndSettle();
            expect(
              t
                  .getSize(
                    find.byKey(
                      const ValueKey('room-chat-panel'),
                      skipOffstage: false,
                    ),
                  )
                  .height,
              lessThanOrEqualTo(chatBeforeMusic),
            );
          } else {
            expect(find.text(l.roomMusicOwnerOnly), findsOneWidget);
            expect(
              find.byKey(const ValueKey('room-music-youtube-link')),
              findsNothing,
            );
          }
          Navigator.of(t.element(find.text(l.roomMusicTitle))).pop();
          await t.pumpAndSettle();
          if (host) {
            expect(
              t.getSize(find.byKey(const ValueKey('room-chat-panel'))).height,
              lessThanOrEqualTo(chatBeforeMusic),
            );
            t.view.viewInsets = FakeViewPadding.zero;
            await t.pumpAndSettle();
          }
          expect(
            t
                .widget<TextField>(
                  find.byKey(const ValueKey('room-chat-composer')),
                )
                .focusNode!
                .hasFocus,
            isFalse,
          );
          if (host) {
            expect(find.byTooltip(l.roomUnlike), findsNothing);
            expect(find.byTooltip(l.roomLike), findsNothing);
            expect(favoriteDeletes, 0);
          } else {
            expect(find.byTooltip(l.roomUnlike), findsOneWidget);
            await t.tap(find.byTooltip(l.roomUnlike));
            await t.pump();
            expect(find.byTooltip(l.roomLike), findsOneWidget);
            expect(favoriteDeletes, 1);
          }
          expect(seatRequests, 0);
          expect(
            find.byWidgetPredicate(
              (w) => w is AvatarCircle && w.user.id == me && w.size == 26,
            ),
            findsOneWidget,
          );
          await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
          await t.pumpAndSettle();
          expect(find.text(l.roomLeaveRoomKeepMembership), findsOneWidget);
          expect(find.text(l.roomLeaveConfirmBody), findsNothing);
          final keepSize = t.getSize(
            find.byKey(const ValueKey('room-exit-keep')),
          );
          final leaveSize = t.getSize(
            find.byKey(const ValueKey('room-exit-leave')),
          );
          expect(keepSize.width, leaveSize.width);
          expect(keepSize.height, leaveSize.height);
          await t.tap(find.byKey(const ValueKey('room-exit-keep')));
          await t.pumpAndSettle();
          expect(find.byType(RoomScreen), findsNothing);
          expect(find.byKey(const ValueKey('room-bubble')), findsOneWidget);
          expect(
            find.byKey(const ValueKey('room-bubble-music-playing')),
            findsNothing,
          );
          expect(leaves, 0);
          expect(favoriteAdds, 0);
          room = {
            ...room,
            'music': {'source': 'library', 'playing': true},
          };
          final showsBeforeHeartbeat = roomShows;
          await t.pump(const Duration(seconds: 21));
          await t.pump(const Duration(milliseconds: 100));
          expect(roomShows, greaterThan(showsBeforeHeartbeat));
          expect(find.byKey(const ValueKey('room-bubble')), findsOneWidget);
          expect(
            find.byKey(const ValueKey('room-bubble-music-playing')),
            findsOneWidget,
          );
          var minimizedPlayer = find.byKey(
            const ValueKey('minimized-music-library:null'),
          );
          expect(minimizedPlayer, findsOneWidget);
          expect(
            t.widget<RoomMusicPlayer>(minimizedPlayer).audioEnabled,
            isTrue,
          );
          unawaited(
            navigatorKey.currentState!.push<void>(
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: '/games/test'),
                builder: (_) => const Scaffold(body: Text('Game')),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('room-bubble')), findsNothing);
          minimizedPlayer = find.byKey(
            const ValueKey('minimized-music-library:null'),
          );
          expect(
            t.widget<RoomMusicPlayer>(minimizedPlayer).audioEnabled,
            isFalse,
          );
          navigatorKey.currentState!.pop();
          // The playing badge pulses continuously, so this route cannot settle.
          await t.pump(const Duration(milliseconds: 500));
          for (
            var attempt = 0;
            attempt < 10 &&
                find.byKey(const ValueKey('room-bubble')).evaluate().isEmpty;
            attempt++
          ) {
            await t.pump(const Duration(milliseconds: 100));
          }
          expect(find.byKey(const ValueKey('room-bubble')), findsOneWidget);
          expect(
            t.widget<RoomMusicPlayer>(minimizedPlayer).audioEnabled,
            isTrue,
          );
          room = {...room, 'music': null};
          await t.pump(const Duration(seconds: 21));
          await t.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('room-bubble-music-playing')),
            findsNothing,
          );
          unawaited(
            navigatorKey.currentState!.push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const Scaffold(body: Center(child: Text('Next'))),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('room-bubble')), findsOneWidget);
          navigatorKey.currentState!.pop();
          await t.pumpAndSettle();
          final bubble = find.byKey(const ValueKey('room-bubble'));
          final beforeDrag = t.getTopLeft(bubble);
          await t.drag(bubble, const Offset(-90, -50));
          await t.pumpAndSettle();
          expect(t.getTopLeft(bubble), isNot(beforeDrag));
          await t.tap(bubble);
          await t.pumpAndSettle();
          expect(find.byType(RoomScreen), findsOneWidget);
          expect(find.byKey(const ValueKey('room-bubble')), findsNothing);
          expect(joins, 2);
          await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-exit-leave')));
          await t.pumpAndSettle();
          expect(find.byType(RoomScreen), findsOneWidget);
          expect(leaves, 1);
          // A confirmed seat update changes the next leave confirmation.
          room = {
            ...room,
            'state_version': 3,
            'seats': [
              for (var i = 1; i <= 9; i++)
                {
                  'position': i,
                  'user': i == 1
                      ? people.firstWhere((p) => p['id'] == me)
                      : null,
                },
            ],
          };
          await t.pump(const Duration(seconds: 2));
          await t.pumpAndSettle();
          await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('room-exit-leave')), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('room-exit-leave')));
          await t.pumpAndSettle();
          expect(find.byType(RoomScreen), findsNothing);
          expect(leaves, 2);
          expect(groupLeaves, 0);
          expect(RoomRepository.membershipChanges.value!.memberCount, 2);
          expect(
            find.byWidgetPredicate((w) => w is AvatarCircle && w.user.id == me),
            findsNothing,
          );
          await t.pumpWidget(const SizedBox());
          await t.pumpAndSettle();
        },
      );
    }
  }
}
