import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_colors.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/features/moments/moments_screen.dart';
import 'package:room_play/features/profile/add_friend_screen.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'friend discovery search keeps accepted friends out of Add friend',
    (t) async {
      final requests = <http.Request>[];
      final auth = AuthController(
        api: ApiClient(
          httpClient: MockClient((request) async {
            requests.add(request);
            final body = switch (request.url.path) {
              '/api/search' => {
                'users': [
                  {
                    'id': '111111',
                    'name': 'Alex Online',
                    'friendship_status': 'accepted',
                    'is_online': true,
                  },
                  {
                    'id': '222222',
                    'name': 'Alex Offline',
                    'friendship_status': 'accepted',
                    'is_online': false,
                  },
                  {
                    'id': '333333',
                    'name': 'Alex Pending',
                    'friendship_status': 'pending',
                    'friend_request_direction': 'received',
                  },
                  {'id': '444444', 'name': 'Alex New'},
                ],
                'rooms': [],
              },
              _ => {'users': []},
            };
            return http.Response(
              jsonEncode(body),
              request.url.path == '/api/friends' ? 503 : 200,
            );
          }),
        ),
      );
      addTearDown(auth.dispose);
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AddFriendScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(AddFriendScreen)));
      await t.enterText(find.byType(TextField), 'Alex');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      for (final (id, color) in [
        ('111111', AppColors.success),
        ('222222', AppColors.danger),
      ]) {
        expect(find.byKey(ValueKey('listed-friend-$id')), findsOneWidget);
        expect(find.byKey(ValueKey('add-friend-$id')), findsNothing);
        final dot = t.widget<Container>(
          find.byKey(ValueKey('avatar-presence-$id')),
        );
        expect((dot.decoration! as BoxDecoration).color, color);
      }
      final pending = find.descendant(
        of: find.byKey(const ValueKey('add-friend-333333')),
        matching: find.widgetWithText(TextButton, l.socialRequestReceived),
      );
      expect(t.widget<TextButton>(pending).onPressed, isNull);
      expect(
        find.widgetWithText(TextButton, l.socialAddFriend),
        findsOneWidget,
      );
      expect(
        requests.where((r) => r.url.path.contains('/friend-requests')),
        isEmpty,
      );
    },
  );

  for (final language in ['en', 'ar']) {
    testWidgets('Home suggestion opens a data-backed profile in $language', (
      t,
    ) async {
      t.view.physicalSize = const Size(430, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final moment = {
        'id': 1,
        'author': {'id': '222222', 'name': 'Visitor'},
        'caption': 'A new moment',
        'image_url': null,
        'created_at': '2026-09-27T00:00:00Z',
        'is_mine': false,
        'liked': false,
        'likes_count': 2,
        'comments_count': 1,
      };
      final api = ApiClient(
        httpClient: MockClient((request) async {
          final path = request.url.path;
          final body = switch (path) {
            '/api/friends' => {
              'friends': [
                {
                  'id': '111111',
                  'name': 'Buddy',
                  'level': 4,
                  'is_online': true,
                },
              ],
            },
            '/api/social/people' => {
              'users': [
                {
                  'id': '222222',
                  'name': 'Visitor',
                  'level': 7,
                  'room_id': '555555',
                  'room_name': 'Games Room',
                  'country_code': 'JO',
                },
              ],
            },
            '/api/profiles/222222' => {
              'profile': {
                'id': '222222',
                'name': 'Visitor',
                'level': 7,
                'followers_count': 2,
                'following_count': 3,
                'moments_count': 1,
                'rooms': [
                  {'id': '555555', 'name': 'Games Room'},
                ],
                'game_stats': [
                  {'game': 'ludo', 'matches_played': 4},
                ],
                'gifts': [
                  {
                    'emoji': '🌹',
                    'name_en': 'Rose',
                    'name_ar': 'وردة',
                    'received_count': 2,
                  },
                ],
              },
            },
            '/api/moments' => {
              'posts': [moment],
            },
            '/api/moments/1' => {'post': moment},
            '/api/moments/1/like' => {
              'post': {...moment, 'liked': true, 'likes_count': 3},
            },
            '/api/moments/1/comments' => {'comments': [], 'next_cursor': null},
            _ => {'data': [], 'unread_count': 0},
          };
          return http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final auth = AuthController(api: api);
      addTearDown(auth.dispose);
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: HomeScreen(onSeeAllGames: () {}, onVoiceRooms: () {}),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(HomeScreen)));
      expect(find.text(l.homeFindFriends), findsOneWidget);
      final friend = find.byKey(const ValueKey('home-friend-111111'));
      final add = find.byKey(const ValueKey('home-friend-add-222222'));
      final homeScroll = find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await t.scrollUntilVisible(add, 130, scrollable: homeScroll);
      expect(friend, findsOneWidget);
      expect(add, findsOneWidget);
      expect(t.getTopLeft(friend).dy, lessThan(t.getTopLeft(add).dy));
      expect(find.text(l.homeYourFriends), findsOneWidget);
      expect(find.text(l.homeOtherPeople), findsOneWidget);
      final friendsHeader = find.ancestor(
        of: find.text(l.homeFindFriends),
        matching: find.byType(SectionHeader),
      );
      await t.ensureVisible(friendsHeader);
      await t.tap(
        find.descendant(of: friendsHeader, matching: find.text(l.actionSeeAll)),
      );
      await t.pumpAndSettle();
      expect(find.byType(AddFriendScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('listed-friend-111111')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('add-friend-222222')), findsOneWidget);
      final listedFriend = find.byKey(const ValueKey('listed-friend-111111'));
      final listedOther = find.byKey(const ValueKey('add-friend-222222'));
      expect(
        t.getTopLeft(listedFriend).dy,
        lessThan(t.getTopLeft(listedOther).dy),
      );
      await t.tap(
        find.descendant(
          of: listedOther,
          matching: find.text(l.socialAddFriend),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(l.socialRequested), findsOneWidget);
      Navigator.of(t.element(find.byType(AddFriendScreen))).pop();
      await t.pumpAndSettle();
      await t.scrollUntilVisible(add, 130, scrollable: homeScroll);
      await t.tap(find.text('Visitor').first);
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      final profileScroll = find
          .descendant(
            of: find.byType(PublicProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final rooms = find.text(l.profileChatRooms);
      await t.scrollUntilVisible(rooms, 110, scrollable: profileScroll);
      expect(find.text('Games Room'), findsWidgets);
      await t.scrollUntilVisible(
        find.text(l.profileGameStats),
        110,
        scrollable: profileScroll,
      );
      expect(find.textContaining('4'), findsWidgets);
      await t.scrollUntilVisible(
        find.text(l.profileGiftsReceived),
        110,
        scrollable: profileScroll,
      );
      expect(find.textContaining('×2'), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('profile-moments-tab')),
        110,
        scrollable: profileScroll,
      );
      await t.tap(find.byKey(const ValueKey('profile-moments-tab')));
      await t.pumpAndSettle();
      expect(find.text('A new moment'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('profile-moment-1')));
      await t.pumpAndSettle();
      expect(find.byType(MomentsScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('moment-like-1')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('moment-like-1')));
      await t.pumpAndSettle();
      expect(find.byTooltip(l.momentsUnlike), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('moment-comments-1')));
      await t.pumpAndSettle();
      expect(find.text(l.momentsNoComments), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
