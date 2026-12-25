import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/games/game_invite_button.dart';
import 'package:room_play/features/games/game_reward_notice.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'invite deduplicates friend and member; reward renders in $language',
      (t) async {
        SharedPreferences.setMockInitialValues({'auth_public_id': 'me'});
        var sends = 0;
        final api = ApiClient(
          httpClient: MockClient((r) async {
            if (r.method == 'POST') {
              sends++;
              return http.Response('{"sent":true}', 200);
            }
            final user = {'id': 'friend', 'name': 'Friend'};
            return http.Response(
              jsonEncode(
                r.url.path.endsWith('/friends')
                    ? {
                        'friends': [user],
                      }
                    : {
                        'room': {
                          'id': '123456',
                          'name': 'Test',
                          'members': [user],
                          'seats': [],
                        },
                      },
              ),
              200,
            );
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        await t.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: Column(
                  children: [
                    GameInviteButton(roomId: '123456', game: 'pool'),
                    GameRewardNotice(
                      session: {
                        'reward': {'gold': 50},
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(GameInviteButton)));
        expect(find.text(l.gameRewardEarned(50)), findsOneWidget);
        await t.tap(find.byType(IconButton));
        await t.pumpAndSettle();
        expect(find.text('Friend'), findsOneWidget);
        await t.tap(find.widgetWithText(TextButton, l.gameInvite));
        await t.pumpAndSettle();
        expect(find.text(l.socialInvited), findsOneWidget);
        expect(sends, 1);
        expect(t.takeException(), isNull);
      },
    );
  }
}
