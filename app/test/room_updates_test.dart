import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/locale/locale_controller.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_dragon_painter.dart';
import 'package:room_play/features/rooms/room_membership_invitation_dialog.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/main.dart';
import 'package:room_play/features/shell/main_shell.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Future<void> _room(
  WidgetTester t,
  String language, {
  bool moderator = false,
  List<http.Request>? requests,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'auth_token': 'token',
    'auth_public_id': '222222',
    'room_welcome_seen_222222_123456': true,
  });
  final people = [
    {'id': '111111', 'name': 'Owner', 'is_host': true},
    {'id': '222222', 'name': 'Me', 'is_moderator': moderator},
    {'id': '333333', 'name': 'Shaker'},
  ];
  final room = {
    'id': '123456',
    'name': 'Zafer room',
    'members': people,
    'host': people.first,
    'is_group_member': false,
    'state_version': 1,
    'seats': [
      for (var i = 1; i <= 10; i++)
        {'position': i, 'user': i == 1 ? people.first : null},
    ],
  };
  var friendRequested = false;
  final api = ApiClient(
    httpClient: MockClient((request) async {
      requests?.add(request);
      if (request.url.path.endsWith('/messages')) {
        return _json({
          'messages': [
            {
              'id': '1',
              'type': 'activity',
              'sender': people.last,
              'text': 'room_favorited',
              'activity': {
                'event': 'room_favorited',
                'actor_name': 'Shaker',
                'room_name': 'Zafer room',
              },
            },
            {
              'id': '2',
              'type': 'text',
              'sender': people[1],
              'text': 'Hello friends',
            },
          ],
        });
      }
      if (request.url.path == '/api/profiles/222222') {
        return _json({
          'profile': {...people[1], 'is_me': true, 'level': 3},
        });
      }
      if (request.url.path == '/api/profiles/333333') {
        return _json({
          'profile': {
            ...people.last,
            'level': 5,
            if (friendRequested) 'friendship_status': 'pending',
            if (friendRequested) 'friend_request_direction': 'sent',
            'relationships': [
              {
                'id': 1,
                'type': 'brotherhood',
                'status': 'accepted',
                'partner': people.first,
              },
            ],
          },
        });
      }
      if (request.url.path == '/api/profiles/111111') {
        return _json({
          'profile': {...people.first, 'level': 8},
        });
      }
      if (request.url.path == '/api/friend-requests/333333') {
        friendRequested = true;
        return _json({'sent': true});
      }
      if (request.url.path == '/api/favorite-rooms') return _json({'data': []});
      return _json({'room': room, 'games': [], 'friends': []});
    }),
  );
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
        home: RoomScreen(room: Room.fromJson(room, currentUserId: '222222')),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      '$language member actions send a friend request and preselect gifts',
      (t) async {
        final requests = <http.Request>[];
        await _room(t, language, requests: requests);
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        final avatar = find.byKey(const ValueKey('room-waiting-333333'));
        final friend = find.byKey(const ValueKey('room-member-add-friend'));
        await t.tap(avatar);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('room-member-remove')), findsNothing);
        expect(find.byType(PublicProfileScreen), findsNothing);
        expect(
          requests
              .where((r) => r.url.path == '/api/profiles/333333')
              .single
              .url
              .query,
          'preview=1',
        );
        await t.tap(friend);
        await t.pumpAndSettle();
        expect(find.text(l.socialRequestSent), findsOneWidget);
        expect(
          requests.where(
            (r) =>
                r.method == 'POST' &&
                r.url.path == '/api/friend-requests/333333',
          ),
          hasLength(1),
        );
        await t.tap(avatar);
        await t.pumpAndSettle();
        final ink = find.descendant(of: friend, matching: find.byType(InkWell));
        expect(t.widget<InkWell>(ink).onTap, isNull);
        await t.tap(find.byKey(const ValueKey('room-member-gift')));
        await t.pumpAndSettle();
        final recipient = t.widget<DropdownButtonFormField<AppUser>>(
          find.byKey(const ValueKey('gift-recipient')),
        );
        expect(recipient.initialValue?.id, '333333');
        expect(find.byType(RoomScreen), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      '$language a moderator can remove someone from their quick actions',
      (t) async {
        final requests = <http.Request>[];
        await _room(t, language, moderator: true, requests: requests);
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        await t.tap(find.byKey(const ValueKey('room-waiting-333333')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-member-remove')));
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomKickInstant));
        await t.pumpAndSettle();
        final removal = requests
            .where(
              (r) =>
                  r.method == 'DELETE' &&
                  r.url.path.endsWith('/members/333333'),
            )
            .single;
        expect(removal.url.queryParameters['duration_minutes'], '0');
        await t.pumpWidget(const SizedBox());
      },
    );

    for (final moderator in [false, true]) {
      testWidgets(
        '$language only managers can select a new room game: moderator=$moderator',
        (t) async {
          await _room(t, language, moderator: moderator);
          final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
          expect(
            find.text(l.roomActivityFavorite('Shaker', 'Zafer room')),
            findsOneWidget,
          );
          await t.tap(find.byKey(const ValueKey('room-tools-button')));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('room-game-button')));
          await t.pumpAndSettle();
          expect(
            find.text(l.spyTitle),
            moderator ? findsOneWidget : findsNothing,
          );
          expect(
            find.text(l.roomGamesManagersOnly),
            moderator ? findsNothing : findsOneWidget,
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }

    testWidgets('$language tapping my waiting avatar slides my profile up', (
      t,
    ) async {
      await _room(t, language);
      await t.tap(find.byKey(const ValueKey('room-waiting-222222')));
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      expect(
        t.widget<PublicProfileScreen>(find.byType(PublicProfileScreen)).userId,
        '222222',
      );
      expect(
        find.byKey(const ValueKey('room-compact-profile')),
        findsOneWidget,
      );
      final panel = find.byKey(const ValueKey('room-profile-panel'));
      expect(t.getSize(panel).height, closeTo(844 * .40, 1));
      expect(t.getBottomLeft(panel).dy, closeTo(844, 1));
      expect(
        ModalRoute.of(t.element(find.byType(PublicProfileScreen))),
        isA<ModalBottomSheetRoute<String>>(),
      );
      await t.tap(find.byKey(const ValueKey('room-profile-close')));
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsNothing);
      expect(find.byType(RoomScreen), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('$language full and related profiles stay in the room panel', (
      t,
    ) async {
      final requests = <http.Request>[];
      await _room(t, language, requests: requests);
      await t.tap(find.byKey(const ValueKey('room-waiting-333333')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-member-profile')));
      await t.pumpAndSettle();
      final panel = find.byKey(const ValueKey('room-profile-panel'));
      final route = ModalRoute.of(t.element(panel));
      expect(t.getSize(panel).height, closeTo(844 * .40, 1));
      final viewFull = find.byKey(const ValueKey('room-profile-view-full'));
      await t.ensureVisible(viewFull);
      await t.pumpAndSettle();
      await t.tap(viewFull);
      await t.pumpAndSettle();
      final fullHeight = t.getSize(panel).height;
      expect(route, isA<ModalBottomSheetRoute<String>>());
      expect(
        find.byKey(const ValueKey('room-profile-view-full')),
        findsNothing,
      );
      expect(
        t.widget<PublicProfileScreen>(find.byType(PublicProfileScreen)).compact,
        false,
      );
      expect(
        t.widget<PublicProfileScreen>(find.byType(PublicProfileScreen)).inRoom,
        true,
      );
      expect(
        ModalRoute.of(t.element(find.byType(PublicProfileScreen))),
        same(route),
      );
      expect(fullHeight, greaterThan(650));
      expect(t.getTopLeft(panel).dy, greaterThan(20));
      expect(find.byType(RoomScreen), findsOneWidget);

      final partner = find.descendant(
        of: find.byType(PublicProfileScreen),
        matching: find.text('Owner'),
      );
      await t.scrollUntilVisible(
        partner,
        220,
        scrollable: find
            .descendant(
              of: find.byType(PublicProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.pumpAndSettle();
      await t.tap(partner);
      await t.pumpAndSettle();
      expect(
        t.widget<PublicProfileScreen>(find.byType(PublicProfileScreen)).userId,
        '111111',
      );
      expect(
        ModalRoute.of(t.element(find.byType(PublicProfileScreen))),
        same(route),
      );
      await t.tap(find.byKey(const ValueKey('room-profile-back')));
      await t.pumpAndSettle();
      expect(
        t.widget<PublicProfileScreen>(find.byType(PublicProfileScreen)).userId,
        '333333',
      );
      expect(t.getSize(panel).height, closeTo(fullHeight, 1));
      // Back returns to the small card first, then to the room.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(t.getSize(panel).height, closeTo(844 * .40, 1));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(panel, findsNothing);
      expect(find.byType(RoomScreen), findsOneWidget);
      expect(
        requests.where((request) => request.url.path.endsWith('/leave')),
        isEmpty,
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('$language tapping my room chat name opens my full profile', (
      t,
    ) async {
      await _room(t, language);
      await t.tap(find.text('Me'));
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      expect(
        t.widget<PublicProfileScreen>(find.byType(PublicProfileScreen)).userId,
        '222222',
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets(
      '$language membership invitation appears from the shell without auto-joining',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({
          'app_locale': language,
          'auth_token': 'token',
          'auth_public_id': '222222',
        });
        bool? accepted;
        var liveJoins = 0;
        final api = ApiClient(
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/room-membership-invitations') {
              return _json({
                'invitations': [
                  {
                    'id': '1',
                    'room_id': '123456',
                    'room_name': 'Zafer room',
                    'inviter_name': 'Zafer',
                    'updated_at': '1',
                  },
                ],
              });
            }
            if (request.url.path.endsWith('/group-invitation')) {
              accepted = jsonDecode(request.body)['accept'] as bool;
              return _json({
                'room': {'id': '123456', 'is_group_member': true},
              });
            }
            if (request.url.path.endsWith('/join')) liveJoins++;
            return _json({});
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        addTearDown(api.close);
        final locale = LocaleController();
        await locale.load();
        await t.pumpWidget(
          RoomPlayApp(localeController: locale, authController: auth),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(MainShell)));
        expect(find.text(l.roomMembershipInviteTitle), findsOneWidget);
        expect(accepted, isNull);
        await t.tap(find.text(l.socialAccept));
        await t.pumpAndSettle();
        expect(accepted, true);
        expect(liveJoins, 0);
        expect(find.byType(RoomScreen), findsNothing);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      '$language membership invitation waits for consent and can retry a failed accept',
      (t) async {
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token',
          'auth_public_id': '222222',
        });
        var attempts = 0;
        final api = ApiClient(
          httpClient: MockClient((request) async {
            expect(request.method, 'PATCH');
            expect(request.url.path, '/api/rooms/123456/group-invitation');
            expect(jsonDecode(request.body)['accept'], true);
            attempts++;
            if (attempts == 1) return _json({'message': 'Unavailable'}, 500);
            return _json({
              'room': {'id': '123456', 'is_group_member': true},
            });
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        addTearDown(api.close);
        late BuildContext ctx;
        await t.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) {
                  ctx = context;
                  return const Scaffold();
                },
              ),
            ),
          ),
        );
        final future = showRoomMembershipInvitation(
          ctx,
          const RoomMembershipInvitation(
            id: '1',
            roomId: '123456',
            roomName: 'Zafer room',
            inviterName: 'Zafer',
            revision: '1',
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(ctx);
        expect(attempts, 0);
        expect(
          find.text(l.roomMembershipInviteBody('Zafer', 'Zafer room')),
          findsOneWidget,
        );
        await t.tap(find.text(l.socialAccept));
        await t.pumpAndSettle();
        expect(find.text(l.errorNetwork), findsOneWidget);
        await t.tap(find.text(l.socialAccept));
        await t.pumpAndSettle();
        await future;
        expect(attempts, 2);
        expect(find.byType(AlertDialog), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'dragon flight paints entry, flight, fire and exit without errors',
    (t) async {
      for (final progress in [0.0, .15, .35, .6, .85, 1.0]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomPaint(
                painter: RoomDragonPainter(progress),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        expect(t.takeException(), isNull);
      }
    },
  );
}
