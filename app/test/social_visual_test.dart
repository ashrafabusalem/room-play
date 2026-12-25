import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/raised_action_button.dart';

void main() {
  const screenshots = bool.fromEnvironment('SOCIAL_GOLDENS');
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (screenshots) {
      for (final entry in {
        'Inter': 'assets/fonts/Inter-Variable.ttf',
        'Cairo': 'assets/fonts/Cairo-Variable.ttf',
        'MaterialIcons': r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      }.entries) {
        final bytes = await File(entry.value).readAsBytes();
        await (FontLoader(
          entry.key,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    }
  });
  for (final language in ['en', 'ar']) {
    testWidgets(
      'friends $language: cards, profile actions, request acceptance',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var accepted = false;
        var follows = 0;
        final friend = {
          'id': '123456',
          'name': 'Ashraf أشرف',
          'is_online': true,
          'room_id': '111111',
          'room_name': 'Game night',
        };
        final profile = {
          'id': '123456',
          'name': 'Ashraf أشرف',
          'friendship_status': 'accepted',
          'followers_count': 12,
          'following_count': 8,
          'bio': 'Good games, good company.',
          'is_following': false,
        };
        final api = ApiClient(
          httpClient: MockClient((r) async {
            final path = r.url.path;
            Object body = {};
            if (path.endsWith('/follow')) {
              follows++;
              profile['is_following'] = true;
              body = {'profile': profile};
            } else if (path.contains('/profiles/')) {
              body = {'profile': profile};
            } else if (path.endsWith('/friends')) {
              body = {
                'friends': [
                  friend,
                  {'id': '654321', 'name': 'Sara سارة'},
                ],
              };
            } else if (path == '/api/friend-requests') {
              body = {
                'requests': accepted
                    ? []
                    : [
                        {
                          'id': '1',
                          'user': {'id': '234567', 'name': 'Shaker شاكر'},
                        },
                      ],
              };
            } else if (path == '/api/friend-requests/1') {
              accepted = true;
            } else if (path.endsWith('/followers') ||
                path.endsWith('/following')) {
              body = {
                'users': [friend],
              };
            } else if (path.endsWith('/room-invitations')) {
              body = {'invitations': []};
            }
            return http.Response(
              jsonEncode(body),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final auth = AuthController(api: api);
        addTearDown(auth.dispose);
        await t.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.dark,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SocialHubScreen(),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(SocialHubScreen)));
        expect(find.text('Ashraf أشرف'), findsOneWidget);
        expect(
          find.widgetWithText(RaisedActionButton, l.joinFriend),
          findsOneWidget,
        );
        if (screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/friends_$language.png'),
          );
        }
        await t.tap(find.text('Ashraf أشرف'));
        await t.pumpAndSettle();
        expect(
          find.widgetWithText(FilledButton, l.messagesNewChat),
          findsOneWidget,
        );
        await t.tap(find.text(l.profileFollow));
        await t.pumpAndSettle();
        expect(follows, 1);
        if (screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/friend_profile_$language.png'),
          );
        }
        await t.tap(find.byType(BackButton));
        await t.pumpAndSettle();
        final tab = find.text('${l.socialRequests} (1)');
        await t.ensureVisible(tab);
        await t.tap(tab);
        await t.pumpAndSettle();
        if (screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/friend_requests_$language.png'),
          );
        }
        await t.tap(find.text(l.socialAccept));
        await t.pumpAndSettle();
        expect(accepted, true);
        expect(find.text(l.socialEmptyRequests), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pumpAndSettle();
      },
    );
  }
}
