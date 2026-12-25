import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/messages/messages_screen.dart';
import 'package:room_play/features/profile/add_friend_screen.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('empty Messages suggests people to add in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final requests = <String>[];
      final api = ApiClient(
        httpClient: MockClient((request) async {
          final path = request.url.path;
          Object body = {};
          if (path == '/api/conversations') {
            body = {'conversations': []};
          } else if (path == '/api/friend-requests') {
            body = {'requests': []};
          } else if (path == '/api/social/people') {
            body = {
              'users': [
                {'id': '222222', 'name': 'Sara'},
                {'id': '333333', 'name': 'Omar'},
              ],
            };
          } else if (path == '/api/friend-requests/222222') {
            requests.add(path);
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
      await tester.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: MessagesScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(
        tester.element(find.byType(MessagesScreen)),
      );
      expect(find.text(l.messagesDiscoverEmpty), findsOneWidget);
      expect(
        find.byKey(const ValueKey('messages-suggestion-222222')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('messages-suggestion-333333')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('messages-suggestion-222222')),
          matching: find.widgetWithText(TextButton, l.socialAddFriend),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(find.text(l.socialRequested), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Messages opens Friends, add friend, and requests in $language',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var sent = false;
        final api = ApiClient(
          httpClient: MockClient((request) async {
            final path = request.url.path;
            Object body = {};
            if (path == '/api/conversations') {
              body = {'conversations': []};
            } else if (path == '/api/friend-requests') {
              body = {
                'requests': [
                  {
                    'id': '1',
                    'user': {'id': '111111', 'name': 'Rami'},
                  },
                ],
              };
            } else if (path == '/api/friends') {
              body = {'friends': []};
            } else if (path == '/api/room-invitations') {
              body = {'invitations': []};
            } else if (path == '/api/social/followers' ||
                path == '/api/social/following') {
              body = {'users': []};
            } else if (path == '/api/search') {
              body = {
                'users': [
                  {'id': '222222', 'name': 'Sara'},
                ],
                'rooms': [],
              };
            } else if (path == '/api/friend-requests/222222') {
              sent = true;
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
        await tester.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: MessagesScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(
          tester.element(find.byType(MessagesScreen)),
        );
        expect(
          find.byKey(const ValueKey('messages-friend-requests')),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip(l.socialFriends));
        await tester.pumpAndSettle();
        expect(find.byType(SocialHubScreen), findsOneWidget);
        await tester.tap(find.byTooltip(l.socialAddFriend));
        await tester.pumpAndSettle();
        expect(find.byType(AddFriendScreen), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Sara');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('add-friend-222222')), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, l.socialAddFriend));
        await tester.pumpAndSettle();
        expect(sent, isTrue);
        expect(find.text(l.socialRequested), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('messages-friend-requests')),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 3);
      },
    );
  }
}
