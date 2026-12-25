import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

Future<void> _pump(
  WidgetTester t,
  String language,
  String me,
  MockClient server,
  String profileId,
) async {
  t.view.physicalSize = const Size(430, 940);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'auth_token': 'test-token',
    'auth_public_id': me,
  });
  final auth = AuthController(api: ApiClient(httpClient: server));
  addTearDown(auth.dispose);
  await auth.restore();
  await t.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PublicProfileScreen(userId: profileId),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester t, Finder target) async {
  final scroll = find
      .descendant(
        of: find.byType(PublicProfileScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  await t.scrollUntilVisible(target, 120, scrollable: scroll);
  await t.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'own profile links to each social list and copies ID in $language',
      (t) async {
        String? copiedId;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copiedId = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });
        final server = MockClient((request) async {
          if (request.url.path.endsWith('/profiles/222222')) {
            return _json({
              'profile': {
                'id': '222222',
                'name': 'Me',
                'level': 1,
                'is_me': true,
                'followers_count': 4,
                'following_count': 3,
              },
            });
          }
          if (request.url.path.endsWith('/friends')) {
            return _json({
              'friends': [
                {'id': '111111', 'name': 'Friend', 'level': 1},
              ],
            });
          }
          if (request.url.path.endsWith('/social/followers') ||
              request.url.path.endsWith('/social/following')) {
            return _json({'users': []});
          }
          if (request.url.path.endsWith('/friend-requests')) {
            return _json({'requests': []});
          }
          if (request.url.path.endsWith('/room-invitations')) {
            return _json({'invitations': []});
          }
          return _json({});
        });
        await _pump(t, language, '222222', server, '222222');

        expect(
          t.widget<GestureDetector>(
            find.byKey(const ValueKey('profile-hero-avatar-edit')),
          ).onTap,
          isNotNull,
        );
        expect(
          t.widget<GestureDetector>(
            find.byKey(const ValueKey('profile-hero-banner-edit')),
          ).onTap,
          isNotNull,
        );

        await t.tap(find.byKey(const ValueKey('public-profile-id-copy')));
        await t.pump();
        expect(copiedId, '222222');

        for (final (key, tab) in [
          ('public-profile-friends', 0),
          ('public-profile-followers', 1),
          ('public-profile-following', 2),
        ]) {
          await t.tap(find.byKey(ValueKey(key)));
          await t.pumpAndSettle();
          expect(find.byType(SocialHubScreen), findsOneWidget);
          expect(
            t.widget<SocialHubScreen>(find.byType(SocialHubScreen)).initialTab,
            tab,
          );
          Navigator.of(t.element(find.byType(SocialHubScreen))).pop();
          await t.pumpAndSettle();
        }
      },
    );

    testWidgets('requests an engaged connection with consent in $language', (
      t,
    ) async {
      var requested = false;
      var sentType = '';
      final server = MockClient((request) async {
        if (request.url.path.endsWith('/relationships') &&
            request.method == 'POST') {
          sentType = (jsonDecode(request.body) as Map)['type'] as String;
          requested = true;
          return _json({
            'relationship': {'id': 1},
          });
        }
        if (request.url.path.endsWith('/profiles/222222')) {
          return _json({
            'profile': {
              'id': '222222',
              'name': 'Partner',
              'level': 1,
              'relationships': requested
                  ? [
                      {
                        'id': 1,
                        'type': sentType,
                        'status': 'pending',
                        'requested_by_me': true,
                        'partner': {'id': '111111', 'name': 'Me'},
                      },
                    ]
                  : [],
            },
          });
        }
        return _json({});
      });
      await _pump(t, language, '111111', server, '222222');
      expect(
        t.widget<GestureDetector>(
          find.byKey(const ValueKey('profile-hero-avatar-edit')),
        ).onTap,
        isNull,
      );
      expect(
        t.widget<GestureDetector>(
          find.byKey(const ValueKey('profile-hero-banner-edit')),
        ).onTap,
        isNull,
      );
      final l = AppLocalizations.of(
        t.element(find.byType(PublicProfileScreen)),
      );
      final button = find.byKey(const ValueKey('relationship-request'));
      await _scrollTo(t, button);
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('relationship-type-engaged')));
      await t.pumpAndSettle();
      expect(sentType, 'engaged');
      expect(find.text(l.relationshipPendingOutgoing), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('accepts an incoming connection in $language', (t) async {
      var accepted = false;
      final server = MockClient((request) async {
        if (request.url.path.endsWith('/relationships/1') &&
            request.method == 'PATCH') {
          expect((jsonDecode(request.body) as Map)['action'], 'accept');
          accepted = true;
          return _json({
            'relationship': {'id': 1},
          });
        }
        if (request.url.path.endsWith('/profiles/222222')) {
          return _json({
            'profile': {
              'id': '222222',
              'name': 'Me',
              'level': 1,
              'is_me': true,
              'relationships': [
                {
                  'id': 1,
                  'type': 'engaged',
                  'status': accepted ? 'accepted' : 'pending',
                  'requested_by_me': false,
                  'partner': {'id': '111111', 'name': 'Partner'},
                },
              ],
            },
          });
        }
        return _json({});
      });
      await _pump(t, language, '222222', server, '222222');
      final l = AppLocalizations.of(
        t.element(find.byType(PublicProfileScreen)),
      );
      await _scrollTo(t, find.text(l.relationshipAccept));
      await t.tap(find.text(l.relationshipAccept));
      await t.pumpAndSettle();
      expect(accepted, isTrue);
      expect(find.text(l.relationshipEnd), findsOneWidget);
      expect(find.text(l.relationshipPendingIncoming), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('changes a connection from my profile in $language', (t) async {
      String? requestedPath;
      String? requestedType;
      final server = MockClient((request) async {
        if (request.url.path.endsWith('/relationships') &&
            request.method == 'POST') {
          requestedPath = request.url.path;
          requestedType = (jsonDecode(request.body) as Map)['type'] as String;
          return _json({
            'relationship': {'id': 1},
          });
        }
        if (request.url.path.endsWith('/profiles/222222')) {
          return _json({
            'profile': {
              'id': '222222',
              'name': 'Me',
              'level': 1,
              'is_me': true,
              'relationships': [
                {
                  'id': 1,
                  'type': 'dating',
                  'status': 'accepted',
                  'requested_by_me': true,
                  'partner': {'id': '111111', 'name': 'Partner'},
                },
              ],
            },
          });
        }
        return _json({});
      });
      await _pump(t, language, '222222', server, '222222');
      final l = AppLocalizations.of(
        t.element(find.byType(PublicProfileScreen)),
      );
      await _scrollTo(t, find.text(l.relationshipChange));
      await t.tap(find.text(l.relationshipChange));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('relationship-type-married')));
      await t.pumpAndSettle();
      expect(requestedPath, endsWith('/profiles/111111/relationships'));
      expect(requestedType, 'married');
      expect(t.takeException(), isNull);
    });
  }
}
