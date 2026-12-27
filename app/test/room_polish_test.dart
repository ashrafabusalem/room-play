import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/locale/locale_controller.dart';
import 'package:room_play/core/theme/app_palette.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/core/theme/appearance_controller.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/wallet_repository.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/profile/profile_screen.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'appearance_and_motion_test.dart' show pumpThemedScreen;

class PolishRoomServer {
  bool seated = true;
  bool micLocked = false;
  bool micMuted = true;
  bool manager = false;
  String? membershipStatus;
  int balance = 25;
  int version = 1;
  final requests = <http.Request>[];

  List<Map<String, Object?>> get people => [
    {'id': '111111', 'name': 'Owner', 'is_host': !manager},
    {
      'id': '222222',
      'name': 'Me',
      'coins': balance,
      'mic_locked': micLocked,
      'is_host': manager,
    },
    {'id': '333333', 'name': 'Shaker', 'mic_locked': false},
  ];
  Map<String, Object?> get room => {
    'id': '123456',
    'name': 'Friendly room',
    'seat_count': 4,
    'host': people[manager ? 1 : 0],
    'members': people,
    'is_group_member': manager || membershipStatus == 'accepted',
    'group_join_request_pending': membershipStatus == 'pending',
    'group_join_request_status': membershipStatus,
    'state_version': version,
    'seats': [
      {'position': 1, 'user': seated ? people[1] : null, 'mic_muted': micMuted},
      {'position': 2, 'user': people.last, 'mic_muted': true},
      {'position': 3},
      {'position': 4},
    ],
  };
  Future<http.Response> respond(http.Request r) async {
    requests.add(r);
    final p = r.url.path;
    Object body = {'room': room, 'games': []};
    if (p == '/api/favorite-rooms') body = {'data': []};
    if (p.endsWith('/messages')) body = {'messages': []};
    if (p.endsWith('/group-members')) body = {'members': people};
    if (p.endsWith('/group-membership') && r.method == 'POST') {
      membershipStatus = 'pending';
      version++;
      body = {'room': room};
    }
    if (p.endsWith('/seat') && r.method == 'DELETE') {
      seated = false;
      version++;
      body = {'room': room};
    }
    if (p.endsWith('/microphone')) {
      micMuted = jsonDecode(r.body)['muted'] as bool;
      version++;
      body = {'room': room};
    }
    if (p.endsWith('/microphone-lock')) {
      version++;
      body = {'room': room};
    }
    if (p == '/api/wallet') body = {'balance': balance, 'transactions': []};
    if (p == '/api/gifts') {
      body = {
        'gifts': [
          {
            'id': 1,
            'name': 'Rose',
            'emoji': '🌹',
            'price': 10,
            'animation': 'rain',
          },
          for (var i = 2; i <= 15; i++)
            {
              'id': i,
              'name': 'Gift $i',
              'emoji': '🎁',
              'price': 100,
              'animation': 'rain',
            },
        ],
      };
    }
    if (p.endsWith('/gifts/1')) {
      if (jsonDecode(r.body)['recipient_id'] != '222222') balance -= 10;
      body = {
        'gift': {'id': 1},
        'balance': balance,
        'recipient_balance': balance,
        'room_message': null,
      };
    }
    if (p.startsWith('/api/profiles/')) {
      body = {
        'profile': {'id': '333333', 'name': 'Shaker', 'level': 18},
      };
    }
    return http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

Future<PolishRoomServer> openPolishedRoom(
  WidgetTester t,
  String language, {
  ThemeMode mode = ThemeMode.dark,
  bool manager = false,
  PolishRoomServer? fixture,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'auth_token': 'token',
    'auth_public_id': '222222',
    'auth_name': 'Me',
    'app_theme_mode': mode.name,
    'app_locale': language,
    'room_welcome_seen_222222_123456': true,
  });
  final server = (fixture ?? PolishRoomServer())..manager = manager;
  final api = ApiClient(httpClient: MockClient(server.respond));
  final auth = AuthController(api: api);
  await auth.restore();
  final appearance = AppearanceController();
  await appearance.load();
  final locale = LocaleController();
  await locale.load();
  addTearDown(api.close);
  addTearDown(auth.dispose);
  addTearDown(appearance.dispose);
  addTearDown(locale.dispose);
  await t.pumpWidget(
    AuthScope(
      controller: auth,
      child: LocaleScope(
        controller: locale,
        child: AppearanceScope(
          controller: appearance,
          child: ListenableBuilder(
            listenable: appearance,
            builder: (_, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: appearance.mode,
              locale: Locale(language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: RoomScreen(
                room: Room.fromJson(server.room, currentUserId: '222222'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return server;
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('own seat confirms leaving the seat not the room $language', (
      t,
    ) async {
      final server = await openPolishedRoom(t, language);
      final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
      await t.tap(find.byKey(const ValueKey('room-seat-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-member-leave-seat')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('room-leave-seat-confirm')),
        findsOneWidget,
      );
      expect(server.requests.where((r) => r.method == 'DELETE'), isEmpty);
      await t.tap(find.text(l.commonCancel));
      await t.pumpAndSettle();
      expect(server.seated, isTrue);
      await t.tap(find.byKey(const ValueKey('room-seat-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-member-leave-seat')));
      await t.pumpAndSettle();
      await t.tap(find.text(l.roomLeaveSeat));
      await t.pumpAndSettle();
      expect(server.seated, isFalse);
      expect(
        server.requests.where(
          (r) => r.url.path.endsWith('/seat') && r.method == 'DELETE',
        ),
        hasLength(1),
      );
      expect(
        server.requests.where(
          (r) =>
              r.url.path.endsWith('/leave') ||
              r.url.path.endsWith('/group-membership'),
        ),
        isEmpty,
      );
      expect(find.byKey(const ValueKey('room-waiting-222222')), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('server mic lock updates own control immediately $language', (
      t,
    ) async {
      final server = await openPolishedRoom(t, language);
      server.micLocked = true;
      server.version++;
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
      expect(find.byTooltip(l.roomMicrophoneLocked), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('room-mic-toggle')));
      await t.pumpAndSettle();
      expect(find.text(l.roomMicrophoneLockedBody), findsOneWidget);
      expect(
        server.requests.where((r) => r.url.path.endsWith('/microphone')),
        isEmpty,
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('room stays dark in light mode, sheets included $language', (
      t,
    ) async {
      await openPolishedRoom(t, language, mode: ThemeMode.light);
      final context = t.element(find.byKey(const ValueKey('room-chat-panel')));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(
        AppPalette.of(context).textPrimary.computeLuminance(),
        greaterThan(.7),
      );
      final l = AppLocalizations.of(context);
      await t.tap(find.byTooltip(l.roomControlMore).first);
      await t.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      expect(Theme.of(t.element(sheet)).brightness, Brightness.dark);
      Navigator.of(t.element(sheet)).pop();
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('room-chat-composer')),
        'Keep my draft',
      );
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      expect(find.text('Keep my draft'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('in-room profile is a preview and room ID copies $language', (
      t,
    ) async {
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final server = await openPolishedRoom(t, language);
      await t.tap(find.byKey(const ValueKey('room-id-copy')));
      await t.pumpAndSettle();
      expect(copied, '123456');
      await t.tap(find.text('Shaker').first);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-member-profile')));
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsOneWidget);
      expect(
        server.requests.where((r) => r.url.path == '/api/profiles/333333'),
        hasLength(2),
      );
      expect(
        server.requests
            .where((r) => r.url.path == '/api/profiles/333333')
            .every((r) => r.url.queryParameters['preview'] == '1'),
        isTrue,
      );
      final viewFull = find.byKey(const ValueKey('room-profile-view-full'));
      await t.ensureVisible(viewFull);
      await t.pumpAndSettle();
      await t.tap(viewFull);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('public-profile-id-copy')));
      await t.pumpAndSettle();
      expect(copied, '333333');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets(
      'membership decision refreshes while info stays open $language',
      (t) async {
        final server = await openPolishedRoom(t, language);
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        await t.tap(find.text('Friendly room'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(l.roomRequestMembership));
        await t.tap(find.text(l.roomRequestMembership));
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('room-membership-status')),
          findsOneWidget,
        );
        server.membershipStatus = 'declined';
        server.version++;
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(l.roomJoinRequestDeclinedBody));
        expect(find.text(l.roomJoinRequestDeclinedBody), findsOneWidget);
        server.membershipStatus = 'accepted';
        server.version++;
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(find.text(l.roomJoinRequestAccepted), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets(
      'gift sheet shows live wallet and self gift sends only once $language',
      (t) async {
        final server = await openPolishedRoom(t, language);
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        await t.tap(find.byKey(const ValueKey('room-open-gifts')));
        await t.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('gift-balance')),
            matching: find.text('25'),
          ),
          findsOneWidget,
        );
        await t.tap(find.byKey(const ValueKey('gift-recipient')));
        await t.pumpAndSettle();
        await t.tap(find.text(l.giftRecipientSelf).last);
        await t.pumpAndSettle();
        await t.ensureVisible(find.byKey(const ValueKey('room-gift-1')));
        await t.tap(find.byKey(const ValueKey('room-gift-1')));
        await t.pumpAndSettle();
        final sent = server.requests
            .where((r) => r.url.path.endsWith('/gifts/1'))
            .toList();
        expect(sent, hasLength(1));
        expect(jsonDecode(sent.single.body)['recipient_id'], '222222');
        expect(server.balance, 25);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets('manager can lock a seated member with a control $language', (
      t,
    ) async {
      final server = await openPolishedRoom(t, language, manager: true);
      final avatar = find.descendant(
        of: find.byKey(const ValueKey('room-seat-2')),
        matching: find.byWidgetPredicate(
          (w) => w is GestureDetector && w.onLongPress != null,
        ),
      );
      await t.longPress(avatar.first);
      await t.pumpAndSettle();
      final lock = find.byKey(const ValueKey('room-seat-mic-lock-2'));
      expect(lock, findsOneWidget);
      await t.tap(lock);
      await t.pumpAndSettle();
      expect(
        server.requests.where(
          (r) => r.url.path.endsWith('/seats/2/microphone-lock'),
        ),
        hasLength(1),
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
    testWidgets(
      'wallet updates the profile without changing accounts $language',
      (t) async {
        await pumpThemedScreen(t, const ProfileScreen(), language);
        WalletRepository.publishBalance('222222', 42);
        await t.pumpAndSettle();
        expect(
          t
              .widget<Text>(find.byKey(const ValueKey('profile-gold-balance')))
              .data,
          '42',
        );
        WalletRepository.publishBalance('333333', 999);
        await t.pumpAndSettle();
        expect(
          t
              .widget<Text>(find.byKey(const ValueKey('profile-gold-balance')))
              .data,
          '42',
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets('insufficient self gift does not send or spend $language', (
      t,
    ) async {
      final server = await openPolishedRoom(t, language);
      server.balance = 5;
      final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
      await t.tap(find.byKey(const ValueKey('room-open-gifts')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('gift-recipient')));
      await t.pumpAndSettle();
      await t.tap(find.text(l.giftRecipientSelf).last);
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('room-gift-1')));
      await t.tap(find.byKey(const ValueKey('room-gift-1')));
      await t.pumpAndSettle();
      expect(find.text(l.giftInsufficientGold), findsOneWidget);
      expect(server.balance, 5);
      expect(
        server.requests.where((r) => r.url.path.endsWith('/gifts/1')),
        isEmpty,
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
