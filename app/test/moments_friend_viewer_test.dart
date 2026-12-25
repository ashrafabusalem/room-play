import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/moments/moments_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('Moments $language: photo viewer and author friendship', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      var requests = 0;
      final posts = [
        _post(1, '111111', 'Friend', 'accepted'),
        _post(
          2,
          '222222',
          'New person',
          null,
          images: [
            'https://example.com/one.png',
            'https://example.com/two.png',
          ],
        ),
      ];
      final api = ApiClient(
        httpClient: MockClient((r) async {
          if (r.url.path == '/api/friend-requests/222222') {
            requests++;
            return http.Response('{"request_id":"1"}', 201);
          }
          return http.Response(
            jsonEncode({'posts': posts, 'next_cursor': null}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(api.close);
      final auth = AuthController(api: api);
      addTearDown(auth.dispose);
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MomentsScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(MomentsScreen)));
      expect(find.byTooltip(l.socialAlreadyFriends), findsOneWidget);
      expect(find.byTooltip(l.socialAddFriend), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('moment-friend-222222')));
      await t.pumpAndSettle();
      expect(requests, 1);
      expect(find.byTooltip(l.socialRequested), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('moment-photo-2-0')));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(MomentsScreen), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      await t.drag(
        find.byType(PageView),
        Offset(language == 'ar' ? 500 : -500, 0),
      );
      await t.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      await t.tap(find.byTooltip(l.momentsClosePhoto));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('moment-photo-2-0')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('moment-photo-2-1')));
      await t.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      await t.tapAt(const Offset(8, 8));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}

Map<String, dynamic> _post(
  int id,
  String userId,
  String name,
  String? friendshipStatus, {
  List<String> images = const [],
}) => {
  'id': id,
  'author': {'id': userId, 'name': name},
  'caption': '',
  'image_url': images.isEmpty ? null : images.first,
  'image_urls': images,
  'created_at': '2026-09-26T10:00:00Z',
  'is_mine': false,
  'liked': false,
  'likes_count': 0,
  'comments_count': 0,
  'friendship_status': friendshipStatus,
};
