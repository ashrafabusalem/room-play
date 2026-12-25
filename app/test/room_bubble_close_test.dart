import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/room_bubble.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'long-press bubble drop leaves only after confirmation in $language',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token',
          'auth_public_id': '111111',
        });
        var leaveRequests = 0;
        final api = ApiClient(
          httpClient: MockClient((request) async {
            if (request.method == 'DELETE' &&
                request.url.path == '/api/rooms/123456/leave') {
              leaveRequests++;
              return http.Response(
                jsonEncode({
                  if (leaveRequests == 1) 'message': 'Try again',
                  if (leaveRequests > 1)
                    'room': {
                      'id': '123456',
                      'name': 'Test Room',
                      'members': [],
                    },
                }),
                leaveRequests == 1 ? 500 : 200,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response('{}', 404);
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        final navigatorKey = GlobalKey<NavigatorState>();
        late BuildContext bubbleContext;
        await tester.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => RoomBubbleHost(
                navigatorKey: navigatorKey,
                child: Builder(
                  builder: (context) {
                    bubbleContext = context;
                    return child!;
                  },
                ),
              ),
              home: const Scaffold(body: Text('Home')),
            ),
          ),
        );
        RoomBubbleScope.maybeOf(bubbleContext)!.minimize(
          const Room(
            id: '123456',
            numericId: '123456',
            name: 'Test Room',
            language: 'EN',
            memberCount: 1,
            members: [],
          ),
        );
        await tester.pump();
        final bubble = find.byKey(const ValueKey('room-bubble'));
        final target = find.byKey(const ValueKey('room-bubble-close-target'));
        expect(bubble, findsOneWidget);
        expect(target, findsNothing);

        Future<void> dropBubble() async {
          final gesture = await tester.startGesture(tester.getCenter(bubble));
          await tester.pump(const Duration(milliseconds: 600));
          expect(target, findsOneWidget);
          await gesture.moveTo(tester.getCenter(target));
          await tester.pump();
          expect(
            find.byKey(const ValueKey('room-bubble-close-active')),
            findsOneWidget,
          );
          await gesture.up();
          await tester.pumpAndSettle();
        }

        await dropBubble();
        expect(leaveRequests, 1);
        expect(bubble, findsOneWidget);
        expect(target, findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);

        await dropBubble();
        expect(leaveRequests, 2);
        expect(bubble, findsNothing);
        expect(target, findsNothing);
        expect(RoomBubbleScope.maybeOf(bubbleContext)!.room, isNull);
        api.close();
      },
    );
  }
}
