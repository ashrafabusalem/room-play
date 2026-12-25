import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'another profile opens its own friends and follow lists in $language',
      (tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final paths = <String>[];
        final api = ApiClient(
          httpClient: MockClient((request) async {
            final path = request.url.path;
            paths.add(path);
            final body = path == '/api/profiles/222222'
                ? {
                    'profile': {
                      'id': '222222',
                      'name': 'Guest',
                      'level': 1,
                      'friends_count': 1,
                      'followers_count': 1,
                      'following_count': 1,
                      'is_me': false,
                    },
                  }
                : path.startsWith('/api/profiles/222222/social/')
                ? {
                    'users': [
                      {
                        'id': path.endsWith('/friends')
                            ? '300001'
                            : path.endsWith('/followers')
                            ? '300002'
                            : '300003',
                        'name': path.endsWith('/friends')
                            ? 'Room Friend'
                            : path.endsWith('/followers')
                            ? 'Room Follower'
                            : 'Room Following',
                      },
                    ],
                  }
                : <String, dynamic>{};
            return http.Response(
              jsonEncode(body),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final auth = AuthController(api: api);
        addTearDown(auth.dispose);
        await tester.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PublicProfileScreen(userId: '222222'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final (key, tab, person, kind) in [
          ('public-profile-friends', 0, 'Room Friend', 'friends'),
          ('public-profile-followers', 1, 'Room Follower', 'followers'),
          ('public-profile-following', 2, 'Room Following', 'following'),
        ]) {
          await tester.ensureVisible(find.byKey(ValueKey(key)));
          await tester.tap(find.byKey(ValueKey(key)));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<SocialHubScreen>(find.byType(SocialHubScreen))
                .initialTab,
            tab,
          );
          expect(find.text(person), findsOneWidget);
          expect(paths, contains('/api/profiles/222222/social/$kind'));
          Navigator.of(tester.element(find.byType(SocialHubScreen))).pop();
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
