import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/profile_screen.dart';
import 'package:room_play/features/profile/profile_identity_header.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'appearance_and_motion_test.dart' show pumpThemedScreen;

Future<List<http.Request>> pumpModernPublicProfile(
  WidgetTester t,
  String language, {
  ThemeMode mode = ThemeMode.dark,
  String? friendship = 'accepted',
  String direction = 'sent',
  bool blockedBy = false,
  VoidCallback? onGift,
  bool failActions = false,
}) async {
  t.view.physicalSize = const Size(360, 740);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'auth_public_id': '222222'});
  final requests = <http.Request>[];
  var following = false;
  var status = friendship;
  Map<String, Object?> profile() => {
    'id': '333333',
    'name': language == 'ar' ? 'شاكر' : 'Shaker',
    'level': 18,
    'friends_count': 7,
    'followers_count': 12,
    'following_count': 8,
    'is_following': following,
    'friendship_status': status,
    'friend_request_direction': direction,
    'blocked_by': blockedBy,
    'bio': language == 'ar'
        ? 'أوقات جميلة وأصدقاء جدد 🎮'
        : 'Good games and good company. 🎮',
    'country_code': 'JO',
  };
  final api = ApiClient(
    httpClient: MockClient((request) async {
      requests.add(request);
      final path = request.url.path;
      if (path.endsWith('/follow')) following = request.method == 'POST';
      if (path.endsWith('/friends/333333') && request.method == 'DELETE') {
        status = null;
      }
      if (path.endsWith('/friend-requests/333333')) status = 'pending';
      if (failActions && request.method != 'GET') {
        return http.Response(
          jsonEncode({'message': 'Unavailable'}),
          path.endsWith('/conversations') ? 403 : 500,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/friend-requests')) {
        return http.Response(
          jsonEncode({
            'requests': [
              {
                'id': '77',
                'user': {'id': '333333', 'name': 'Shaker'},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({'profile': profile()}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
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
        theme: mode == ThemeMode.light ? AppTheme.light : AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PublicProfileScreen(userId: '333333', onGift: onGift),
      ),
    ),
  );
  await t.pumpAndSettle();
  return requests;
}

void main() {
  for (final language in ['en', 'ar']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'account profile keeps settings out of content $language ${mode.name}',
        (t) async {
          await pumpThemedScreen(
            t,
            const ProfileScreen(),
            language,
            mode: mode,
            size: const Size(360, 740),
          );
          final l = AppLocalizations.of(t.element(find.byType(ProfileScreen)));
          expect(find.byType(ProfileIdentityHeader), findsNothing);
          expect(find.text(l.appearanceTitle), findsNothing);
          expect(find.text(l.authSignOut), findsNothing);
          expect(find.text(l.profileHelp), findsNothing);
          final visitors = find.byKey(const ValueKey('profile-visitors-top'));
          final relationships = find.byKey(
            const ValueKey('profile-relationships'),
          );
          await t.ensureVisible(visitors);
          expect(
            t.getTopLeft(visitors).dy,
            greaterThan(t.getTopLeft(find.text(l.profileTopUp)).dy),
          );
          expect(
            t.getTopLeft(visitors).dy,
            lessThan(t.getTopLeft(relationships).dy),
          );
          await t.tap(find.byKey(const ValueKey('profile-my-moments')));
          await t.pumpAndSettle();
          expect(find.byType(PublicProfileScreen), findsOneWidget);
          expect(find.byType(ProfileIdentityHeader), findsOneWidget);
          expect(find.text(l.profileNoMoments), findsOneWidget);
          await t.tap(find.byType(BackButton));
          await t.pumpAndSettle();
          await t.ensureVisible(find.byKey(const ValueKey('profile-settings')));
          await t.tap(find.byKey(const ValueKey('profile-settings')));
          await t.pumpAndSettle();
          expect(find.text(l.appearanceTitle), findsOneWidget);
          expect(find.text(l.profileLanguage), findsOneWidget);
          expect(find.text(l.privacySafetyTitle), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );

      testWidgets(
        'compact action row retains follow gift and unfriend $language ${mode.name}',
        (t) async {
          var gifts = 0;
          final requests = await pumpModernPublicProfile(
            t,
            language,
            mode: mode,
            onGift: () => gifts++,
          );
          final l = AppLocalizations.of(
            t.element(find.byType(PublicProfileScreen)),
          );
          final row = find.byKey(const ValueKey('profile-action-row'));
          await t.ensureVisible(row);
          expect(
            find.descendant(of: row, matching: find.byType(FilledButton)),
            findsOneWidget,
          );
          expect(find.text(l.socialRemoveFriend), findsNothing);
          final primary = find.byKey(const ValueKey('profile-primary-action'));
          expect(
            find.descendant(
              of: primary,
              matching: find.text(l.messagesNewChat),
            ),
            findsOneWidget,
          );
          final gift = find.byKey(const ValueKey('profile-send-gift'));
          final follow = find.byKey(const ValueKey('profile-follow'));
          expect(
            (t.getCenter(gift).dy - t.getCenter(primary).dy).abs(),
            lessThan(1),
          );
          await t.tap(gift);
          await t.pumpAndSettle();
          expect(gifts, 1);
          await t.tap(follow);
          await t.pumpAndSettle();
          expect(
            requests.any(
              (r) => r.method == 'POST' && r.url.path.endsWith('/follow'),
            ),
            isTrue,
          );
          await t.tap(follow);
          await t.pumpAndSettle();
          expect(
            requests.any(
              (r) => r.method == 'DELETE' && r.url.path.endsWith('/follow'),
            ),
            isTrue,
          );
          await t.tap(find.byKey(const ValueKey('profile-more')));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('profile-remove-friend')));
          await t.pumpAndSettle();
          // Nothing is removed until the person confirms.
          expect(
            requests.any((r) => r.url.path.endsWith('/friends/333333')),
            isFalse,
          );
          await t.tap(find.byKey(const ValueKey('remove-friend-confirm')));
          await t.pumpAndSettle();
          expect(
            requests.any(
              (r) =>
                  r.method == 'DELETE' &&
                  r.url.path.endsWith('/friends/333333'),
            ),
            isTrue,
          );
          expect(find.text(l.socialAddFriend), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
    for (final direction in ['sent', 'received']) {
      testWidgets(
        'pending request does not duplicate send $language $direction',
        (t) async {
          final requests = await pumpModernPublicProfile(
            t,
            language,
            friendship: 'pending',
            direction: direction,
          );
          final action = find.byKey(const ValueKey('profile-primary-action'));
          await t.ensureVisible(action);
          // A sent request waits; a received one is answered right here.
          expect(
            t.widget<FilledButton>(action).onPressed,
            direction == 'sent' ? isNull : isNotNull,
          );
          if (direction == 'received') {
            await t.tap(action);
            await t.pumpAndSettle();
            final answer = requests.singleWhere((r) => r.method == 'PATCH');
            expect(answer.url.path, endsWith('/friend-requests/77'));
            expect(jsonDecode(answer.body), {'accept': true});
          }
          expect(requests.where((r) => r.method == 'POST'), isEmpty);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
    testWidgets('blocked-by profile has no contact action row $language', (
      t,
    ) async {
      await pumpModernPublicProfile(t, language, blockedBy: true);
      expect(find.byKey(const ValueKey('profile-action-row')), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('failed actions are reported and stay usable $language', (
      t,
    ) async {
      await pumpModernPublicProfile(
        t,
        language,
        friendship: null,
        failActions: true,
      );
      final l = AppLocalizations.of(
        t.element(find.byType(PublicProfileScreen)),
      );
      final follow = find.byKey(const ValueKey('profile-follow'));
      await t.tap(follow);
      await t.pumpAndSettle();
      expect(find.text(l.profileActionFailed), findsOneWidget);
      expect(t.widget<OutlinedButton>(follow).onPressed, isNotNull);
      ScaffoldMessenger.of(t.element(follow)).removeCurrentSnackBar();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('profile-message')));
      await t.pumpAndSettle();
      expect(find.text(l.profileMessagesClosed), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('blocking asks first $language', (t) async {
      final requests = await pumpModernPublicProfile(t, language);
      final l = AppLocalizations.of(
        t.element(find.byType(PublicProfileScreen)),
      );
      bool blocked() => requests.any((r) => r.url.path.endsWith('/block'));
      Future<void> openBlock() async {
        await t.tap(find.byKey(const ValueKey('profile-more')));
        await t.pumpAndSettle();
        await t.tap(find.text(l.profileBlock));
        await t.pumpAndSettle();
      }

      await openBlock();
      await t.tap(find.text(l.commonCancel));
      await t.pumpAndSettle();
      expect(blocked(), isFalse);
      await openBlock();
      await t.tap(find.byKey(const ValueKey('profile-block-confirm')));
      await t.pumpAndSettle();
      expect(blocked(), isTrue);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('add friend still sends a real request $language', (t) async {
      final requests = await pumpModernPublicProfile(
        t,
        language,
        friendship: null,
      );
      final action = find.byKey(const ValueKey('profile-primary-action'));
      await t.ensureVisible(action);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(
        requests.where(
          (r) =>
              r.method == 'POST' &&
              r.url.path.endsWith('/friend-requests/333333'),
        ),
        hasLength(1),
      );
      expect(t.widget<FilledButton>(action).onPressed, isNull);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
