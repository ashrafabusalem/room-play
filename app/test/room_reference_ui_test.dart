import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/messages/messages_screen.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('room $language opens member, group info and messages sheets', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      const guest = AppUser(id: '222222', name: 'Shaker');
      const room = Room(
        id: 'sample-room',
        numericId: '123456',
        name: 'Friendly room',
        language: 'EN',
        memberCount: 1,
        members: [guest],
        seats: [Seat(index: 1, user: guest)],
        description: 'Welcome friends',
      );
      final api = ApiClient(
        httpClient: MockClient((request) async {
          final body = switch (request.url.path) {
            '/api/profiles/222222' => {
              'profile': {
                'id': '222222',
                'name': 'Shaker',
                'level': 3,
                'followers_count': 0,
                'following_count': 0,
              },
            },
            '/api/conversations' => {'conversations': []},
            '/api/friend-requests' => {'requests': []},
            _ => <String, dynamic>{},
          };
          return http.Response(
            jsonEncode(body),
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
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RoomScreen(room: room),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));

      await t.tap(find.text('Friendly room'));
      await t.pumpAndSettle();
      expect(find.text(l.roomMembers), findsOneWidget);
      expect(find.text('Welcome friends'), findsOneWidget);
      expect(find.text(l.roomRequestMembership), findsOneWidget);
      await t.tap(find.text(l.roomMembers));
      await t.pumpAndSettle();
      expect(find.text('Shaker'), findsWidgets);
      await t.tap(find.byType(ListTile).last);
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      final viewFull = find.byKey(const ValueKey('room-profile-view-full'));
      await t.ensureVisible(viewFull);
      await t.pumpAndSettle();
      await t.tap(viewFull);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('room-compact-profile')), findsNothing);
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('profile-send-gift')),
        300,
        scrollable: find
            .descendant(
              of: find.byType(PublicProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.descendant(
          of: find.byType(PublicProfileScreen),
          matching: find.byTooltip(l.giftSendTitle),
        ),
        findsOneWidget,
      );
      await t.scrollUntilVisible(
        find.byTooltip(l.profileSettingsTitle),
        -120,
        scrollable: find
            .descendant(
              of: find.byType(PublicProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.tap(find.byTooltip(l.profileSettingsTitle));
      await t.pumpAndSettle();
      expect(find.text(l.profileBlock), findsOneWidget);
      Navigator.of(t.element(find.text(l.profileBlock))).pop();
      await t.pumpAndSettle();
      Navigator.of(t.element(find.byType(PublicProfileScreen))).pop();
      await t.pumpAndSettle();

      await t.tap(find.byTooltip(l.messagesTitle));
      await t.pumpAndSettle();
      expect(find.byType(MessagesScreen), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
