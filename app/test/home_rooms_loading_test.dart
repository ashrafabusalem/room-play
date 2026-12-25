import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Future<void> _showHome(
  WidgetTester tester,
  MockClient server, {
  String language = 'en',
}) async {
  tester.view.physicalSize = const Size(430, 2800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'auth_token': 'test-token',
    'auth_name': 'Tester',
    'auth_email': 'tester@example.com',
  });
  final auth = AuthController(
    api: ApiClient(httpClient: server, baseUrl: 'http://test.local'),
  );
  await auth.restore();
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HomeScreen(onSeeAllGames: () {}, onVoiceRooms: () {}),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('home shows no sample rooms before real rooms arrive', (
    tester,
  ) async {
    final pendingRooms = Completer<http.Response>();
    final server = MockClient((request) async {
      if (request.url.path == '/api/rooms') return pendingRooms.future;
      return _json({'data': [], 'offers': [], 'unread_count': 0});
    });
    await _showHome(tester, server);

    expect(find.text('Loading rooms…'), findsOneWidget);
    expect(find.text('Chill & Talk'), findsNothing);
    expect(find.text('Squad Goals'), findsNothing);

    pendingRooms.complete(
      _json({
        'data': [
          {
            'id': '123456',
            'name': 'Server Room',
            'language': 'EN',
            'member_count': 2,
            'members': <Object>[],
            'seats': <Object>[],
          },
        ],
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server Room'), findsOneWidget);
    expect(find.text('Loading rooms…'), findsNothing);
    expect(find.text('Chill & Talk'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unavailable room feed shows retry, then a real empty state', (
    tester,
  ) async {
    final pendingRooms = Completer<http.Response>();
    var calls = 0;
    final server = MockClient((request) async {
      if (request.url.path == '/api/rooms') {
        calls++;
        return calls == 1 ? pendingRooms.future : _json({'data': []});
      }
      return _json({'data': [], 'offers': [], 'unread_count': 0});
    });
    await _showHome(tester, server, language: 'ar');

    expect(find.text('جارٍ تحميل الغرف…'), findsOneWidget);
    expect(find.text('Chill & Talk'), findsNothing);
    pendingRooms.complete(_json({'message': 'unavailable'}, 503));
    await tester.pumpAndSettle();

    expect(
      find.text('تعذّر تحميل الغرف. تحقق من اتصالك وحاول مجددًا.'),
      findsOneWidget,
    );
    expect(find.text('Chill & Talk'), findsNothing);
    await tester.tap(find.text('حاول مجددًا'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('لا توجد غرف نشطة الآن.'), findsOneWidget);
    expect(find.text('Chill & Talk'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
