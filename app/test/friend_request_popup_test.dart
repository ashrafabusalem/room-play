import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/locale/locale_controller.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/shell/main_shell.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  for (final language in ['en', 'ar']) {
    for (final accept in [true, false]) {
      testWidgets(
        'friend request pop-up ${accept ? 'accepts' : 'declines'} in $language',
        (tester) async {
          tester.view.physicalSize = const Size(430, 940);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          SharedPreferences.setMockInitialValues({
            'app_locale': language,
            'auth_token': 'test-token',
            'auth_public_id': '222222',
          });
          bool? response;
          final server = MockClient((request) async {
            final path = request.url.path;
            if (path.endsWith('/friend-requests') && request.method == 'GET') {
              return _json({
                'requests': response != null
                    ? []
                    : [
                        {
                          'id': '9',
                          'user': {'id': '111111', 'name': 'New Friend'},
                        },
                      ],
              });
            }
            if (path.endsWith('/friend-requests/9') &&
                request.method == 'PATCH') {
              response = (jsonDecode(request.body) as Map)['accept'] as bool;
              return _json({'message': 'ok'});
            }
            if (path.endsWith('/relationships/pending')) {
              return _json({'relationships': []});
            }
            if (path.endsWith('/notifications')) {
              return _json({'notifications': [], 'unread_count': 0});
            }
            return _json({});
          });
          final auth = AuthController(
            api: ApiClient(httpClient: server, baseUrl: 'http://test.local'),
          );
          addTearDown(auth.dispose);
          await auth.restore();
          final locale = LocaleController();
          await locale.load();
          await tester.pumpWidget(
            RoomPlayApp(localeController: locale, authController: auth),
          );
          await tester.pumpAndSettle();
          final l = AppLocalizations.of(tester.element(find.byType(MainShell)));
          expect(find.text(l.friendRequestPopupTitle), findsOneWidget);
          expect(
            find.text(l.friendRequestPopupBody('New Friend')),
            findsOneWidget,
          );
          expect(find.text(l.relationshipPopupTitle), findsNothing);
          await tester.tap(
            find.text(
              accept
                  ? l.friendRequestPopupAccept
                  : l.friendRequestPopupDecline,
            ),
          );
          await tester.pumpAndSettle();
          expect(response, accept);
          expect(find.text(l.friendRequestPopupTitle), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
