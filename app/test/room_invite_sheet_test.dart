import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_invite_sheet.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('invite sheet finds and invites a non-friend in $language', (
      tester,
    ) async {
      final calls = <String>[];
      final api = ApiClient(
        baseUrl: 'https://example.test',
        httpClient: MockClient((request) async {
          calls.add(
            '${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}',
          );
          if (request.url.path == '/api/friends') {
            return http.Response(
              jsonEncode({
                'friends': [
                  {'id': '200001', 'name': 'Friend'},
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/search') {
            return http.Response(
              jsonEncode({
                'users': [
                  {'id': '300001', 'name': 'Stranger'},
                ],
                'rooms': [],
              }),
              200,
            );
          }
          if (request.url.path == '/api/rooms/123456/invitations/300001') {
            return http.Response(jsonEncode({'invitation_id': '1'}), 201);
          }
          return http.Response('{}', 404);
        }),
      );
      const room = Room(
        id: '123456',
        numericId: '123456',
        name: 'Test room',
        language: 'EN',
        memberCount: 1,
        members: [AppUser(id: '100001', name: 'Host')],
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => RoomInviteSheet(
                    room: room,
                    api: api,
                    currentUserId: '100001',
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Friend'), findsOneWidget);
      final sheet = tester.getSize(find.byKey(const Key('room-invite-sheet')));
      expect(sheet.height, greaterThan(400));

      await tester.enterText(
        find.byKey(const Key('room-invite-search')),
        'Stranger',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-invite-user-300001')), findsOneWidget);
      expect(find.text('Friend'), findsNothing);
      expect(calls, contains('GET /api/search?q=Stranger'));

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('room-invite-user-300001')),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, contains('POST /api/rooms/123456/invitations/300001'));
      expect(find.byKey(const Key('room-invite-sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
      api.close();
    });
  }
}
