import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_seat_count_selector.dart';
import 'package:room_play/features/rooms/room_seat_layout.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

Future<List<http.Request>> openRefinedRoom(
  WidgetTester t,
  String language,
) async {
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
    {'id': '222222', 'name': 'Me'},
    {'id': '333333', 'name': 'Shaker'},
  ];
  final room = {
    'id': '123456',
    'name': 'Friendly room',
    'host': people.first,
    'members': people,
    'state_version': 1,
    'seats': [
      for (var i = 1; i <= 10; i++) {'position': i},
    ],
  };
  final messages = <Map<String, dynamic>>[
    {
      'id': '1',
      'type': 'text',
      'sender': people[1],
      'text': 'My first message',
    },
    {
      'id': '2',
      'type': 'text',
      'sender': people.last,
      'text': 'Hello from Shaker',
    },
    {
      'id': '3',
      'type': 'gift',
      'sender': people.first,
      'text': 'Rose',
      'gift': {
        'emoji': '🌹',
        'name_en': 'Rose',
        'name_ar': 'وردة',
        'recipient_name': 'Shaker',
      },
    },
    {'id': '4', 'type': 'activity', 'text': 'Activity notice'},
  ];
  final requests = <http.Request>[];
  final api = ApiClient(
    httpClient: MockClient((request) async {
      requests.add(request);
      final path = request.url.path;
      if (path.endsWith('/messages')) {
        if (request.method == 'POST') {
          final message = {
            'id': '${messages.length + 1}',
            'type': 'text',
            'sender': people[1],
            'text': jsonDecode(request.body)['text'],
          };
          messages.add(message);
          return _json({'message': message});
        }
        return _json({'messages': messages});
      }
      if (RegExp(r'/profiles/\d+/social/(friends|followers|following)$')
          .hasMatch(path)) {
        return _json({
          'users': [people.first],
        });
      }
      if (path.startsWith('/api/profiles/')) {
        final id = path.split('/').last;
        final person = people.firstWhere((p) => p['id'] == id);
        return _json({
          'profile': {
            ...person,
            'level': 18,
            'friends_count': 7,
            'followers_count': 12,
            'following_count': 8,
            'bio': 'Good games and good company.',
            'country_code': 'JO',
            'relationships': id == '333333'
                ? [
                    {
                      'id': 1,
                      'type': 'brotherhood',
                      'status': 'accepted',
                      'partner': people.first,
                    },
                  ]
                : [],
          },
        });
      }
      if (path == '/api/favorite-rooms') return _json({'data': []});
      return _json({'room': room, 'games': []});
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
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RoomScreen(room: Room.fromJson(room, currentUserId: '222222')),
      ),
    ),
  );
  await t.pumpAndSettle();
  return requests;
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'chat filters preserve live messages and composer in $language',
      (t) async {
        await openRefinedRoom(t, language);
        Future<void> filter(String value) async {
          final option = find.byKey(
            ValueKey(
              'room-chat-filter-${value.replaceFirst('user:', 'user-')}',
            ),
          );
          await t.tap(find.byKey(const ValueKey('room-chat-filter')));
          await t.pumpAndSettle();
          await t.ensureVisible(option);
          await t.tap(option);
          await t.pumpAndSettle();
        }

        expect(find.text('Hello from Shaker'), findsOneWidget);
        expect(
          t.widget<Text>(find.text('Hello from Shaker')).style!.fontSize,
          14.5,
        );
        await filter('me');
        expect(find.text('My first message'), findsOneWidget);
        expect(find.text('Hello from Shaker'), findsNothing);
        final composer = find.byKey(const ValueKey('room-chat-composer'));
        await t.enterText(composer, 'New live message');
        // The native keyboard and room polling must not reset the chosen filter.
        t.view.viewInsets = const FakeViewPadding(bottom: 280);
        await t.pumpAndSettle();
        await t.tap(find.byIcon(Icons.send_rounded));
        await t.pumpAndSettle();
        expect(find.text('New live message'), findsOneWidget);
        await t.pump(const Duration(seconds: 4));
        await t.pumpAndSettle();
        expect(find.text('New live message'), findsOneWidget);
        expect(find.text('Hello from Shaker'), findsNothing);
        t.view.viewInsets = const FakeViewPadding();
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        await filter('user:333333');
        expect(find.text('Hello from Shaker'), findsOneWidget);
        expect(find.text('My first message'), findsNothing);
        await filter('gifts');
        expect(find.text('Hello from Shaker'), findsNothing);
        expect(
          find.byKey(const ValueKey('room-chat-avatar-3')),
          findsOneWidget,
        );
        await filter('system');
        expect(find.text('Activity notice'), findsOneWidget);
        await filter('all');
        expect(find.text('Hello from Shaker'), findsOneWidget);
        expect(find.text('New live message'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'social lists and relationships remain inside room panel in $language',
      (t) async {
        final requests = await openRefinedRoom(t, language);
        await t.tap(find.byKey(const ValueKey('room-waiting-333333')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-member-profile')));
        await t.pumpAndSettle();
        final panel = find.byKey(const ValueKey('room-profile-panel'));
        final route = ModalRoute.of(t.element(panel));
        final smallHeight = t.getSize(panel).height;
        for (final kind in ['friends', 'followers', 'following']) {
          await t.tap(find.byKey(ValueKey('public-profile-$kind')));
          await t.pumpAndSettle();
          expect(find.byType(SocialHubScreen), findsOneWidget);
          expect(
            ModalRoute.of(t.element(find.byType(SocialHubScreen))),
            same(route),
          );
          final socialOwner = find.descendant(
            of: find.byType(SocialHubScreen),
            matching: find.text('Owner'),
          );
          expect(socialOwner, findsOneWidget);
          await t.tap(socialOwner);
          await t.pumpAndSettle();
          expect(
            t
                .widget<PublicProfileScreen>(find.byType(PublicProfileScreen))
                .userId,
            '111111',
          );
          expect(
            ModalRoute.of(t.element(find.byType(PublicProfileScreen))),
            same(route),
          );
          await t.tap(find.byKey(const ValueKey('room-profile-back')));
          await t.pumpAndSettle();
          expect(find.byType(SocialHubScreen), findsOneWidget);
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
          expect(t.getSize(panel).height, closeTo(smallHeight, 1));
        }
        // Returning to a cached profile does not refetch it or leave the room.
        expect(
          requests.where((r) => r.url.path == '/api/profiles/333333').length,
          2,
        );
        expect(requests.where((r) => r.url.path.endsWith('/leave')), isEmpty);
        final l = AppLocalizations.of(
          t.element(find.byType(PublicProfileScreen)),
        );
        await t.scrollUntilVisible(
          find.text(l.profileRelationships),
          140,
          scrollable: find
              .descendant(
                of: find.byType(PublicProfileScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await t.pumpAndSettle();
        expect(find.text(l.relationshipBrotherhood), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets('seat preview pictures match wide row counts in $language', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomSeatCountSelector(value: 10, onChanged: (_) {}),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final count in RoomSeatCountSelector.choices) {
        final picture = find.byKey(ValueKey('seat-layout-preview-$count'));
        expect(
          find.descendant(
            of: picture,
            matching: find.byIcon(Icons.chair_alt_rounded),
          ),
          findsNWidgets(count),
        );
        final rows = t
            .widgetList<Row>(
              find.descendant(of: picture, matching: find.byType(Row)),
            )
            .toList();
        expect(rows.length, roomSeatRows(count));
        expect(rows.first.children.length, roomSeatColumns(count));
      }
      expect(t.takeException(), isNull);
    });
  }
}
