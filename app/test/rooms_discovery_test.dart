import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/rooms_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_country.dart';
import 'package:room_play/features/rooms/country_picker.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'country search stays above the keyboard in ${locale.languageCode}',
      (t) async {
        t.view.physicalSize = const Size(360, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => showRoomCountryPicker(context, const [
                      RoomCountry(
                        code: 'JO',
                        nameEn: 'Jordan',
                        nameAr: 'الأردن',
                        roomCount: 1,
                      ),
                      RoomCountry(
                        code: 'AE',
                        nameEn: 'United Arab Emirates',
                        nameAr: 'الإمارات العربية المتحدة',
                        roomCount: 0,
                      ),
                    ]),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        t.view.viewInsets = const FakeViewPadding(bottom: 300);
        await t.pumpAndSettle();
        await t.enterText(
          find.byType(TextField),
          locale.languageCode == 'ar' ? 'الأردن' : 'Jordan',
        );
        await t.pumpAndSettle();
        final visibleBottom =
            t.view.physicalSize.height - t.view.viewInsets.bottom;
        expect(
          t.getBottomLeft(find.byType(TextField)).dy,
          lessThan(visibleBottom),
        );
        expect(
          t
              .getBottomLeft(
                find
                    .text(locale.languageCode == 'ar' ? 'الأردن' : 'Jordan')
                    .last,
              )
              .dy,
          lessThan(visibleBottom),
        );
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'Mine, Explore filters and country picker work in ${locale.languageCode}',
      (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token',
          'auth_public_id': '111111',
          'auth_country_code': 'JO',
        });
        final queries = <String>[];
        var followingFeaturedRoom = false;
        Map<String, dynamic> room(String id, String name, String host) => {
          'id': id,
          'name': name,
          'host': {'id': host, 'name': 'Host'},
          'member_count': 1,
          'members': <Object>[],
          'seats': <Object>[],
          'country_code': 'JO',
          'is_featured': true,
        };
        final api = ApiClient(
          httpClient: MockClient((request) async {
            queries.add(request.url.toString());
            Object body;
            if (request.url.path == '/api/room-countries') {
              body = {
                'countries': [
                  {
                    'code': 'JO',
                    'name_en': 'Jordan',
                    'name_ar': 'الأردن',
                    'room_count': 1,
                  },
                  {
                    'code': 'AE',
                    'name_en': 'United Arab Emirates',
                    'name_ar': 'الإمارات العربية المتحدة',
                    'room_count': 0,
                  },
                ],
              };
            } else if (request.url.path == '/api/content') {
              body = {
                'room_banners': [
                  {
                    'id': '1',
                    'title': 'Explore offer',
                    'subtitle': 'Special banner',
                    'cta': 'Open',
                    'action_type': 'offers',
                  },
                ],
              };
            } else if (request.url.path == '/api/profile' &&
                request.method == 'PATCH') {
              body = {
                'user': {
                  'id': '111111',
                  'name': 'Ashraf',
                  'email': 'a@example.com',
                  'country_code': 'JO',
                  'room_country_code': jsonDecode(
                    request.body,
                  )['room_country_code'],
                },
              };
            } else if (request.url.path == '/api/favorite-rooms') {
              body = {
                'data': followingFeaturedRoom
                    ? [room('333333', 'Featured room', '333333')]
                    : <Object>[],
              };
            } else if (request.url.path == '/api/rooms/333333/favorite') {
              followingFeaturedRoom = request.method == 'PUT';
              body = {'saved': followingFeaturedRoom};
            } else if (request.url.queryParameters['scope'] == 'recent') {
              body = {
                'data': [room('555555', 'Visited room', '333333')],
              };
            } else if (request.url.queryParameters['scope'] == 'mine') {
              body = {
                'data': [
                  room('111111', 'My room', '111111'),
                  room('222222', 'Joined room', '333333'),
                ],
              };
            } else if (request.url.queryParameters['country'] == 'JO') {
              body = {
                'data': [room('333333', 'Jordan room', '333333')],
              };
            } else if (request.url.queryParameters['filter'] == 'pk') {
              body = {
                'data': [room('444444', 'PK room', '333333')],
              };
            } else {
              body = {
                'data': [room('333333', 'Featured room', '333333')],
              };
            }
            return http.Response(
              jsonEncode(body),
              200,
              headers: {'content-type': 'application/json'},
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
              theme: AppTheme.dark,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: RoomsScreen()),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(RoomsScreen)));
        expect(find.text('My room'), findsOneWidget);
        expect(find.text('Joined room'), findsOneWidget);
        await t.tap(find.text(l.roomsExplore));
        await t.pumpAndSettle();
        expect(find.text('Explore offer'), findsOneWidget);
        expect(
          t.getSize(find.byKey(const ValueKey('explore-banner-slider'))).height,
          100,
        );
        expect(find.text('Featured room'), findsWidgets);
        expect(find.text(l.roomInvitationJoin), findsNothing);
        expect(find.byKey(const ValueKey('room-open-333333')), findsOneWidget);
        await t.tap(find.byTooltip(l.roomLike).first);
        await t.pumpAndSettle();
        expect(find.byTooltip(l.roomUnlike), findsOneWidget);
        expect(
          queries.any((q) => q.contains('/rooms/333333/favorite')),
          isTrue,
        );
        await t.tap(find.text(l.roomsMine));
        await t.pumpAndSettle();
        expect(find.text(l.roomsFollowing), findsOneWidget);
        expect(find.text('Featured room'), findsNothing);
        await t.tap(find.text(l.roomsRecent));
        await t.pumpAndSettle();
        expect(find.text('My room'), findsOneWidget);
        expect(find.text('Visited room'), findsOneWidget);
        expect(find.text('Joined room'), findsNothing);
        await t.tap(find.byKey(const ValueKey('rooms-mine-liked')));
        await t.pumpAndSettle();
        expect(find.text('Featured room'), findsOneWidget);
        expect(find.text('Joined room'), findsNothing);
        await t.tap(find.text(l.roomsFollowing));
        await t.pumpAndSettle();
        expect(find.text('My room'), findsOneWidget);
        expect(find.text('Joined room'), findsOneWidget);
        await t.tap(find.text(l.roomsExplore));
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomsPk));
        await t.pumpAndSettle();
        expect(queries.any((q) => q.contains('filter=pk')), isTrue);
        expect(find.text('PK room'), findsWidgets);
        await t.tap(find.byKey(const ValueKey('rooms-tab-country')));
        await t.pumpAndSettle();
        expect(queries.any((q) => q.contains('country=JO')), isTrue);
        expect(find.text('Jordan room'), findsOneWidget);
        await t.tap(find.byType(OutlinedButton));
        await t.pumpAndSettle();
        expect(find.text('🇯🇴'), findsWidgets);
        await t.enterText(find.byType(TextField), 'Emirates');
        await t.pumpAndSettle();
        final emirates = locale.languageCode == 'ar'
            ? 'الإمارات العربية المتحدة'
            : 'United Arab Emirates';
        expect(find.text(emirates), findsOneWidget);
        await t.tap(find.text(emirates));
        await t.pumpAndSettle();
        expect(queries.any((q) => q.contains('country=AE')), isTrue);
        expect(auth.roomCountryCode, 'AE');
        final restored = AuthController(api: api);
        await restored.restore();
        expect(restored.roomCountryCode, 'AE');
        restored.dispose();
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('Arabic room settings fill the width and search countries', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token',
      'auth_public_id': '111111',
      'room_welcome_seen_111111_123456': true,
    });
    var room = <String, dynamic>{
      'id': '123456',
      'name': 'غرفة أشرف',
      'country_code': 'JO',
      'host': {'id': '111111', 'name': 'أشرف', 'is_host': true},
      'member_count': 1,
      'members': [
        {'id': '111111', 'name': 'أشرف', 'is_host': true},
      ],
      'seats': [
        for (var i = 1; i <= 9; i++) {'position': i, 'user': null},
      ],
    };
    String? savedCountry;
    final api = ApiClient(
      httpClient: MockClient((request) async {
        Object body = {'messages': []};
        if (request.url.path == '/api/room-countries') {
          body = {
            'countries': [
              {
                'code': 'JO',
                'name_en': 'Jordan',
                'name_ar': 'الأردن',
                'room_count': 1,
              },
              {
                'code': 'AE',
                'name_en': 'United Arab Emirates',
                'name_ar': 'الإمارات العربية المتحدة',
                'room_count': 0,
              },
            ],
          };
        } else if (request.url.path.endsWith('/settings')) {
          savedCountry = jsonDecode(request.body)['country_code'] as String?;
          room = {...room, 'country_code': savedCountry};
          body = {'room': room};
        } else if (request.url.path.endsWith('/join')) {
          body = {'room': room};
        } else if (request.url.path == '/api/rooms/123456') {
          body = {'data': room};
        } else if (request.url.path == '/api/favorite-rooms') {
          body = {'data': <Object>[]};
        } else if (request.url.path.endsWith('/reward')) {
          body = {'available': false, 'reward': 0};
        }
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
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
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomScreen(
              room: Room.fromJson(room, currentUserId: '111111'),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.more_horiz_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('إعدادات الغرفة'));
    await t.pumpAndSettle();
    expect(
      t.getSize(find.byKey(const ValueKey('room-settings-sheet'))).width,
      greaterThan(350),
    );
    await t.scrollUntilVisible(
      find.text('الأردن'),
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('room-settings-sheet')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await Scrollable.ensureVisible(
      t.element(
        find
            .ancestor(
              of: find.text('الأردن').last,
              matching: find.byType(ListTile),
            )
            .first,
      ),
      alignment: .3,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('الأردن').last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'الإمارات');
    await t.pumpAndSettle();
    await t.tap(find.text('الإمارات العربية المتحدة'));
    await t.pumpAndSettle();
    await t.tap(find.text('حفظ التغييرات').last);
    await t.pumpAndSettle();
    expect(savedCountry, 'AE');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
