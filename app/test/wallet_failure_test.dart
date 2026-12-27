import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/wallet_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('wallet offers a retry instead of loading forever', (t) async {
    SharedPreferences.setMockInitialValues({});
    var online = false;
    final api = ApiClient(
      httpClient: MockClient(
        (_) async => online
            ? http.Response(
                jsonEncode({
                  'wallet': {'balance': 1250, 'transactions': []},
                  'balance': 1250,
                  'transactions': [],
                }),
                200,
                headers: {'content-type': 'application/json'},
              )
            : http.Response('', 500),
      ),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await t.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const WalletScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    online = true;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('Try again'), findsNothing);
    // White on the dark card, in the light theme too.
    expect(t.widget<Text>(find.text('1,250')).style?.color, Colors.white);
    expect(t.takeException(), isNull);
  });
}
