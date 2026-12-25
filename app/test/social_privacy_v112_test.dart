import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/privacy_safety_screen.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/features/rooms/room_chat_filters.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

Future<void> openSocialV112(
  WidgetTester t,
  String language,
  bool light,
  Widget child, {
  bool fail = false,
  ValueChanged<bool>? onPrivacy,
}) async {
  t.view.physicalSize = const Size(320, 720);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final api = ApiClient(
    httpClient: MockClient((r) async {
      Object data = {};
      if (r.url.path == '/api/friends') {
        data = {
          'friends': [
            {'id': '300001', 'name': 'Zed offline', 'is_online': false},
            {'id': '300002', 'name': 'Ada online', 'is_online': true},
            {'id': '300003', 'name': 'Bo online', 'is_online': true},
          ],
        };
      }
      if (r.url.path == '/api/profile' && r.method == 'PATCH') {
        onPrivacy?.call(jsonDecode(r.body)['show_online_status'] as bool);
        if (fail) {
          return http.Response(
            '{}',
            500,
            headers: {'content-type': 'application/json'},
          );
        }
      }
      return http.Response(
        jsonEncode(data),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
  final auth = AuthController(api: api);
  addTearDown(auth.dispose);
  addTearDown(api.close);
  await t.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: light ? AppTheme.light : AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets(
        'friends presence filters and online ordering $language $light',
        (t) async {
          await openSocialV112(t, language, light, const SocialHubScreen());
          expect(
            t.getTopLeft(find.text('Ada online')).dy,
            lessThan(t.getTopLeft(find.text('Zed offline')).dy),
          );
          await t.tap(find.byKey(const Key('friends-filter-online')));
          await t.pumpAndSettle();
          expect(find.text('Ada online'), findsOneWidget);
          expect(find.text('Bo online'), findsOneWidget);
          expect(find.text('Zed offline'), findsNothing);
          await t.tap(find.byKey(const Key('friends-filter-offline')));
          await t.pumpAndSettle();
          expect(find.text('Zed offline'), findsOneWidget);
          expect(find.text('Ada online'), findsNothing);
          await t.tap(find.byKey(const Key('friends-filter-all')));
          await t.pumpAndSettle();
          expect(find.text('Ada online'), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
    testWidgets(
      'online privacy persists and failed changes roll back $language',
      (t) async {
        bool? value;
        await openSocialV112(
          t,
          language,
          false,
          const PrivacySafetyScreen(messagePrivacy: 'everyone'),
          onPrivacy: (v) => value = v,
        );
        await t.tap(find.byKey(const Key('online-privacy-switch')));
        await t.pumpAndSettle();
        expect(value, false);
        expect(
          t
              .widget<SwitchListTile>(
                find.byKey(const Key('online-privacy-switch')),
              )
              .value,
          false,
        );
        await t.pumpWidget(const SizedBox());
        await openSocialV112(
          t,
          language,
          false,
          const PrivacySafetyScreen(messagePrivacy: 'everyone'),
          fail: true,
        );
        await t.tap(find.byKey(const Key('online-privacy-switch')));
        await t.pumpAndSettle();
        expect(
          t
              .widget<SwitchListTile>(
                find.byKey(const Key('online-privacy-switch')),
              )
              .value,
          true,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets(
      'room chat filter searches audience beyond seats with keyboard $language',
      (t) async {
        String selected = 'all';
        await openSocialV112(
          t,
          language,
          false,
          Scaffold(
            body: RoomChatFilters(
              people: [
                for (var i = 0; i < 60; i++)
                  AppUser(id: '${400000 + i}', name: 'Audience $i'),
              ],
              selected: 'all',
              onSelected: (v) => selected = v,
            ),
          ),
        );
        await t.tap(find.byKey(const Key('room-chat-filter')));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const Key('room-chat-filter-search')),
          '400059',
        );
        await t.pumpAndSettle();
        t.view.viewInsets = const FakeViewPadding(bottom: 280);
        await t.pumpAndSettle();
        final person = find.byKey(const Key('room-chat-filter-user-400059'));
        expect(person, findsOneWidget);
        await t.tap(person);
        await t.pumpAndSettle();
        expect(selected, 'user:400059');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
