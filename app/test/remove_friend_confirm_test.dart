import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the friends list removes nobody on a single tap', (t) async {
    SharedPreferences.setMockInitialValues({});
    final deletes = <String>[];
    final api = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'DELETE') deletes.add(request.url.path);
        return http.Response(
          jsonEncode({
            'friends': [
              {'id': '111111', 'name': 'Lina', 'level': 1},
            ],
            'requests': [],
            'invitations': [],
            'users': [],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await t.pumpWidget(
      AuthScope(
        controller: auth,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SocialHubScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Remove friend'));
    await t.pumpAndSettle();
    expect(find.text('Remove Lina from friends?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(deletes, isEmpty);
    await t.tap(find.byTooltip('Remove friend'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('remove-friend-confirm')));
    await t.pumpAndSettle();
    expect(deletes, ['/api/friends/111111']);
    await t.pumpWidget(const SizedBox());
  });
}
