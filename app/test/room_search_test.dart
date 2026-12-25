import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/features/search/search_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

Map<String, dynamic> room(String id, String name, {String? imageUrl}) => {
  'id': id,
  'name': name,
  'image_url': imageUrl,
  'member_count': 3,
  'members': <Object>[],
  'seats': <Object>[],
};

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'room search suggests real rooms and searches only rooms in $language',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final requests = <String>[];
        final api = ApiClient(
          httpClient: MockClient((request) async {
            requests.add(request.url.toString());
            final body = request.url.path == '/api/search'
                ? {
                    'users': [
                      {'id': '999999', 'name': 'Other user'},
                    ],
                    'rooms': [room('222222', 'Music room')],
                  }
                : {
                    'data': [
                      room('111111', 'Games room'),
                      room('222222', 'Music room'),
                    ],
                  };
            return http.Response(
              jsonEncode(body),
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
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SearchScreen(roomsOnly: true),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(SearchScreen)));
        expect(find.text(l.searchRoomPrompt), findsOneWidget);
        expect(find.text(l.searchRoomSuggestions), findsOneWidget);
        expect(find.text('Games room'), findsOneWidget);
        expect(find.text('Music room'), findsOneWidget);
        expect(find.text('Other user'), findsNothing);
        await t.enterText(find.byType(TextField), 'Music');
        await t.pump(const Duration(milliseconds: 350));
        await t.pumpAndSettle();
        expect(
          requests.any((url) => url.contains('/api/search?q=Music')),
          isTrue,
        );
        expect(find.text('Music room'), findsOneWidget);
        expect(find.text('Games room'), findsNothing);
        expect(find.text('Other user'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('Home recommended room uses its uploaded image', (t) async {
    t.view.physicalSize = const Size(430, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final api = ApiClient(
      httpClient: MockClient((request) async {
        final body = request.url.path == '/api/rooms'
            ? {
                'data': [
                  room(
                    '123456',
                    'Picture room',
                    imageUrl: 'https://example.com/room.jpg',
                  ),
                ],
              }
            : {'data': <Object>[], 'banners': <Object>[], 'unread_count': 0};
        return http.Response(
          jsonEncode(body),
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
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: HomeScreen(onSeeAllGames: () {}, onVoiceRooms: () {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final roomRow = find.text('Picture room');
    await t.scrollUntilVisible(
      roomRow,
      200,
      scrollable: find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.pumpAndSettle();
    final thumbnail = find.byKey(const ValueKey('home-room-thumbnail-123456'));
    expect(thumbnail, findsOneWidget);
    expect(
      find.descendant(of: thumbnail, matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('room search explains what to type when no rooms are available', (
    t,
  ) async {
    final api = ApiClient(
      httpClient: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path == '/api/search'
                ? {'rooms': <Object>[], 'users': <Object>[]}
                : {'data': <Object>[]},
          ),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await t.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SearchScreen(roomsOnly: true),
        ),
      ),
    );
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(SearchScreen)));
    expect(find.text(l.searchRoomPrompt), findsOneWidget);
    expect(find.text(l.searchRoomNoSuggestions), findsOneWidget);
    await t.enterText(find.byType(TextField), 'unknown');
    await t.pump(const Duration(milliseconds: 350));
    await t.pumpAndSettle();
    expect(find.text(l.searchRoomEmpty), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
