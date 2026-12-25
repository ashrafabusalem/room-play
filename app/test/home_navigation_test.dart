import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/features/home/home_links.dart';
import 'package:room_play/features/home/offers_screen.dart';
import 'package:room_play/features/games/games_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  test('external links accept web URLs only', () {
    for (final value in [
      null,
      '',
      'javascript:alert(1)',
      'file:///secret',
      'https://',
      'https://user:pass@example.com',
    ]) {
      expect(homeWebUri(value), isNull);
    }
    expect(homeWebUri('https://example.com/offer')?.host, 'example.com');
  });
  for (final language in ['en', 'ar']) {
    testWidgets('Home links and individual game destinations in $language', (
      t,
    ) async {
      t.view.physicalSize = const Size(430, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final auth = AuthController(
        api: ApiClient(
          httpClient: MockClient(
            (r) async => http.Response(
              jsonEncode({'data': [], 'offers': [], 'unread_count': 0}),
              200,
            ),
          ),
        ),
      );
      addTearDown(auth.dispose);
      var games = 0, rooms = 0;
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: HomeScreen(
                onSeeAllGames: () => games++,
                onVoiceRooms: () => rooms++,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(HomeScreen)));
      await t.tap(find.text(l.bannerPlayGamesCta));
      await t.tap(find.text(l.categoryGames));
      await t.tap(find.text(l.categoryVoiceRooms));
      expect(games, 2);
      expect(rooms, 1);
      await t.tap(find.text(l.categoryParty));
      await t.pumpAndSettle();
      expect(
        t.widget<GamesScreen>(find.byType(GamesScreen)).initialFilter,
        CatalogFilter.party,
      );
      Navigator.of(t.element(find.byType(GamesScreen))).pop();
      await t.pumpAndSettle();
      await t.tap(find.text(l.categoryEvents));
      await t.pumpAndSettle();
      expect(find.text(l.homeOffersEmpty), findsOneWidget);
      Navigator.of(t.element(find.byType(OffersScreen))).pop();
      await t.pumpAndSettle();
      for (final game in [
        CatalogGame.pool,
        CatalogGame.ludo,
        CatalogGame.spy,
        CatalogGame.truth,
      ]) {
        final card = find.byKey(ValueKey('home-game-${game.name}'));
        await t.scrollUntilVisible(
          card,
          language == 'ar' ? -110 : 110,
          scrollable: find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(Scrollable),
              )
              .last,
        );
        await t.ensureVisible(card);
        await t.tap(card);
        await t.pumpAndSettle();
        expect(t.widget<GamesScreen>(find.byType(GamesScreen)).game, game);
        expect(find.text(l.catalogCreate), findsOneWidget);
        expect(find.text(l.catalogJoin), findsOneWidget);
        Navigator.of(t.element(find.byType(GamesScreen))).pop();
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
