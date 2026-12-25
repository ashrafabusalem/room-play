import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/messages/conversation_screen.dart';
import 'package:room_play/features/messages/messages_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

http.Response response(Object value) => http.Response(
  jsonEncode(value),
  200,
  headers: {'content-type': 'application/json'},
);

Widget app(AuthController auth, Widget home) => AuthScope(
  controller: auth,
  child: MaterialApp(
    theme: AppTheme.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

void main() {
  testWidgets('a stale DM poll cannot hide an optimistic sent message', (
    tester,
  ) async {
    var reads = 0;
    final stale = Completer<http.Response>();
    final sent = Completer<http.Response>();
    final api = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          reads++;
          return reads == 1 ? response({'messages': []}) : stale.future;
        }
        return sent.future;
      }),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      app(
        auth,
        const ConversationScreen(
          conversation: Conversation(
            id: '1',
            name: 'Sara',
            preview: '',
            time: '',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(reads, 2);
    await tester.enterText(find.byType(TextField), 'New message');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(find.text('New message'), findsOneWidget);
    stale.complete(response({'messages': []}));
    await tester.pump();
    expect(find.text('New message'), findsOneWidget);
    sent.complete(
      response({
        'message': {
          'id': 2,
          'sender': {'id': '123456', 'name': 'Me'},
          'text': 'New message',
        },
      }),
    );
    await tester.pump();
    expect(find.text('New message'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('conversation list refreshes while Messages is active', (
    tester,
  ) async {
    var preview = 'Old preview';
    final api = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/conversations') {
          return response({
            'conversations': [
              {
                'id': '1',
                'user': {'id': '123456', 'name': 'Sara'},
                'last_message': {
                  'text': preview,
                  'created_at': '2026-09-26T10:00:00Z',
                },
                'unread_count': 0,
              },
            ],
          });
        }
        return response({'requests': []});
      }),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, const Scaffold(body: MessagesScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Old preview'), findsOneWidget);
    preview = 'New preview';
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('New preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
