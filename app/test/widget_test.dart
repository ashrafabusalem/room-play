import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/locale/locale_controller.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/features/home/daily_login_reward_dialog.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/features/profile/profile_screen.dart';
import 'package:room_play/features/profile/profile_banner.dart';
import 'package:room_play/main.dart';

const _user = {
  'id': '567185',
  'name': 'Alex',
  'email': 'alex@example.com',
  'level': 1,
};

// A response from the test server, not a client-side home-screen fallback.
const _serverRoom = {
  'id': 'r_chill',
  'name': 'Chill & Talk',
  'language': 'EN',
  'member_count': 25,
  'members': [
    {'id': 'u_tony', 'name': 'Tony', 'is_host': true},
    {'id': 'u_princess', 'name': 'Princess'},
    {'id': 'u_leo', 'name': 'Leo'},
    {'id': 'u_rose', 'name': 'Rose'},
    {'id': 'u_me', 'name': 'You'},
  ],
  'seats': [
    {
      'position': 1,
      'user': {'id': 'u_tony', 'name': 'Tony', 'is_host': true},
    },
    {
      'position': 2,
      'user': {'id': 'u_princess', 'name': 'Princess'},
    },
    {
      'position': 3,
      'user': {'id': 'u_leo', 'name': 'Leo'},
    },
    {
      'position': 4,
      'user': {'id': 'u_rose', 'name': 'Rose'},
    },
    {
      'position': 5,
      'user': {'id': 'u_me', 'name': 'You', 'mic_muted': true},
      'mic_muted': true,
    },
    {
      'position': 6,
      'user': {'id': 'u_emily', 'name': 'Emily'},
    },
    {'position': 7},
    {'position': 8},
    {'position': 9},
    {'position': 10},
  ],
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// A stand-in Laravel that accepts everything.
MockClient _serverThatAccepts() => MockClient((request) async {
  final path = request.url.path;
  if (path.endsWith('/register')) {
    return _json({'token': 'server-token', 'user': _user}, 201);
  }
  if (path.endsWith('/login')) {
    return _json({'token': 'server-token', 'user': _user});
  }
  if (path.endsWith('/rooms') && request.method == 'GET') {
    return _json({
      'data': [_serverRoom],
    });
  }
  return _json({'message': 'ok'});
});

/// Builds the app with a known language and session, backed by in-memory
/// preferences.
///
/// [signedIn] defaults to true so the shell tests reach the app; the auth tests
/// pass false to land on the login screen instead.
Future<void> _pumpApp(
  WidgetTester tester, {
  String? languageCode,
  String? signedInUserId,
  bool signedIn = true,
  MockClient? server,
}) async {
  SharedPreferences.setMockInitialValues({
    'app_locale': ?languageCode,
    if (signedIn) ...{
      'auth_token': 'mock-token',
      'auth_email': 'alex@example.com',
      'auth_name': 'Alex',
      'auth_public_id': ?signedInUserId,
    },
  });

  // Render at a realistic phone size — the default 800x600 test surface pushes
  // most of the home screen below the fold.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  final locale = LocaleController();
  await locale.load();
  // Never let a test reach the network: an unstubbed call would either hang or
  // fail depending on the machine it runs on.
  final auth = AuthController(
    api: ApiClient(
      httpClient: server ?? _serverThatAccepts(),
      baseUrl: 'http://test.local',
    ),
  );
  await auth.restore();

  await tester.pumpWidget(
    RoomPlayApp(localeController: locale, authController: auth),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollHomeTo(WidgetTester tester, String text) async {
  final scrollable = find
      .descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(find.text(text), 150, scrollable: scrollable);
  await tester.pumpAndSettle();
}

Future<void> _scrollProfileTo(WidgetTester tester, Finder target) async {
  final scrollable = find
      .descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(target, 120, scrollable: scrollable);
  await tester.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'daily login credits and displays the current wallet in $language',
      (tester) async {
        var claims = 0;
        final server = MockClient((request) async {
          switch (request.url.path) {
            case '/api/me':
              return _json({
                'user': {..._user, 'coin_balance': 230},
              });
            case '/api/daily-missions/check_in/claim':
              expect(request.method, 'POST');
              claims++;
              return _json({
                'balance': 235,
                'awarded_gold': claims == 1 ? 5 : 0,
                'streak': 2,
                'resets_at': DateTime.now()
                    .add(const Duration(days: 1))
                    .toIso8601String(),
                'missions': [],
              });
            case '/api/friends':
              return _json({
                'friends': [
                  {'id': '111111', 'name': 'Offline'},
                  {
                    'id': '222222',
                    'name': 'Playing',
                    'is_online': true,
                    'room_id': '123456',
                  },
                ],
              });
            default:
              return _json({'data': [], 'unread_count': 0});
          }
        });
        await _pumpApp(
          tester,
          server: server,
          languageCode: language,
          signedInUserId: '567185',
        );
        final l = AppLocalizations.of(tester.element(find.byType(HomeScreen)));
        expect(find.byType(DailyLoginRewardDialog), findsOneWidget);
        expect(find.text(l.dailyLoginRewardAdded(5)), findsOneWidget);
        await tester.tap(find.text(l.dailyLoginRewardDone));
        await tester.pumpAndSettle();
        final wallet = find.byKey(const ValueKey('home-gold-wallet'));
        expect(
          find.descendant(
            of: wallet,
            matching: find.text(
              NumberFormat.decimalPattern(language).format(235),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('home-quick-friend-222222')),
          findsOneWidget,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(claims, 1);
        expect(find.byType(DailyLoginRewardDialog), findsNothing);
      },
    );
  }

  testWidgets('home shows the game rail and the room list', (tester) async {
    await _pumpApp(tester);

    expect(find.text('Popular Games'), findsOneWidget);
    await _scrollHomeTo(tester, 'Chill & Talk');
    expect(find.text('Recommended Rooms'), findsOneWidget);
    expect(find.text('Chill & Talk'), findsOneWidget);
  });

  testWidgets('tapping a room opens the voice room', (tester) async {
    await _pumpApp(tester);

    await _scrollHomeTo(tester, 'Chill & Talk');
    await tester.tap(find.text('Chill & Talk'));
    await tester.pumpAndSettle();

    expect(find.text('ID: r_chill'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsWidgets);
    // The compact default chat may scroll older messages out of view.
    expect(find.text('Princess'), findsWidgets);
    expect(find.byKey(const ValueKey('room-chat-panel')), findsOneWidget);
  });

  testWidgets('room chat keeps focus when the keyboard opens', (tester) async {
    await _pumpApp(tester);
    await _scrollHomeTo(tester, 'Chill & Talk');
    await tester.tap(find.text('Chill & Talk'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextField, 'Say something...'));
    await tester.pump(const Duration(milliseconds: 500));
    final composer = find.byWidgetPredicate(
      (widget) => widget is TextField && !widget.readOnly,
    );
    expect(composer, findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
    final composerElement = tester.element(composer);
    final composerFocus = tester.widget<TextField>(composer).focusNode!;
    expect(composerFocus.hasFocus, isTrue);
    expect(
      tester
          .widget<Scaffold>(
            find.ancestor(of: composer, matching: find.byType(Scaffold)).first,
          )
          .resizeToAvoidBottomInset,
      isTrue,
    );

    addTearDown(() => tester.view.viewInsets = FakeViewPadding.zero);
    for (final bottom in [300.0, 900.0, 700.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom);
      await tester.pumpAndSettle();
      expect(tester.element(composer), same(composerElement));
      expect(tester.widget<TextField>(composer).focusNode, same(composerFocus));
      expect(composerFocus.hasFocus, isTrue);
    }

    expect(FocusManager.instance.primaryFocus, same(composerFocus));
    // The seats and the bar's buttons make way for the message being typed.
    expect(find.byKey(const ValueKey('room-seat-grid')), findsNothing);
    expect(find.byKey(const ValueKey('room-tools-button')), findsNothing);
    final keyboardTop =
        (tester.view.physicalSize.height - 700) / tester.view.devicePixelRatio;
    expect(tester.getBottomRight(composer).dy, lessThan(keyboardTop));
    await tester.enterText(composer, 'Keyboard stays open');
    await tester.pump();
    expect(find.text('Keyboard stays open'), findsWidgets);

    tester.view.viewInsets = FakeViewPadding.zero;
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Keyboard stays open'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Keyboard stays open'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Keyboard stays open')).style?.fontSize,
      14.5,
    );
  });

  testWidgets('room member can explicitly leave and release the seat', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _scrollHomeTo(tester, 'Chill & Talk');
    await tester.tap(find.text('Chill & Talk'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave room'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this room?'), findsOneWidget);
    expect(find.byKey(const ValueKey('room-exit-keep')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-exit-leave')), findsOneWidget);
  });

  testWidgets('ordinary room member sees that managers choose games', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _scrollHomeTo(tester, 'Chill & Talk');
    await tester.tap(find.text('Chill & Talk'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('room-tools-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-game-button')));
    await tester.pumpAndSettle();
    expect(find.text('Who’s the Spy?'), findsNothing);
    expect(find.text('Truth or Dare'), findsNothing);
    expect(
      find.textContaining('The owner or a moderator chooses the game'),
      findsOneWidget,
    );
  });

  testWidgets('the audience has no microphone button', (tester) async {
    await _pumpApp(tester);

    await _scrollHomeTo(tester, 'Chill & Talk');
    await tester.tap(find.text('Chill & Talk'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('room-tools-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-mic-toggle')), findsNothing);
  });

  testWidgets('bottom nav reaches the profile tab', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Gold balance'), findsOneWidget);
  });

  testWidgets('home Voice Rooms shortcut opens the Rooms tab', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Voice Rooms'));
    await tester.pumpAndSettle();

    expect(find.text('Rooms'), findsOneWidget);
    expect(find.byKey(const ValueKey('rooms-tab-explore')), findsOneWidget);
  });

  testWidgets('home Games shortcut opens the games catalogue', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Games').first);
    await tester.pumpAndSettle();
    expect(find.text('Search games'), findsOneWidget);
  });

  testWidgets('create room button opens the room form and close only closes', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Rooms').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Create a Room'));
    await tester.pumpAndSettle();
    expect(find.text('Create a Room'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Room name'), findsNothing);

    await tester.tap(find.byTooltip('Create a Room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Room'));
    await tester.pumpAndSettle();

    expect(find.text('Room name'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Open Room'),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Open Room'), findsOneWidget);
  });

  testWidgets('created room appears when returning to the Rooms tab', (
    tester,
  ) async {
    const room = {
      'id': '123456',
      'name': 'My Test Room',
      'language': 'EN',
      'tag': 'chatting',
      'member_count': 1,
      'members': <Object>[],
      'seats': <Object>[],
    };
    final server = MockClient((request) async {
      if (request.url.path == '/api/rooms' && request.method == 'POST') {
        return _json({'room': room}, 201);
      }
      if (request.url.path == '/api/rooms' && request.method == 'GET') {
        return _json({
          'data': [room],
        });
      }
      if (request.url.path.endsWith('/join') && request.method == 'POST') {
        return _json({'room': room});
      }
      if (request.url.path.endsWith('/group-membership') &&
          request.method == 'POST') {
        return _json({
          'room': {...room, 'is_group_member': true},
        });
      }
      if (request.url.path.endsWith('/favorite')) {
        return _json({'saved': true});
      }
      if (request.url.path.endsWith('/leave')) return _json({'room': room});
      return _json({'message': 'ok'});
    });
    await _pumpApp(tester, server: server);

    await tester.tap(find.text('Rooms').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Create a Room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Room'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'My Test Room');
    FocusManager.instance.primaryFocus?.unfocus();
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Open Room'),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Room'));
    await tester.pumpAndSettle();
    expect(find.text('ID: 123456'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-exit-keep')));
    await tester.pumpAndSettle();
    expect(find.text('My Test Room'), findsOneWidget);
  });

  testWidgets('see all opens the games catalogue', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('See All').first);
    await tester.pumpAndSettle();

    expect(find.text('Games'), findsWidgets);
    expect(find.text('Create game'), findsWidgets);
    expect(find.text('Join game'), findsWidgets);
  });

  // ------------------------------------------------------------ localisation

  testWidgets('saved Arabic preference renders Arabic strings', (tester) async {
    await _pumpApp(tester, languageCode: 'ar');

    expect(find.text('الألعاب الشائعة'), findsOneWidget);
    await _scrollHomeTo(tester, 'غرف مقترحة');
    expect(find.text('غرف مقترحة'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  testWidgets('Arabic flips the layout to right-to-left', (tester) async {
    await _pumpApp(tester, languageCode: 'ar');

    final direction = Directionality.of(tester.element(find.text('الرئيسية')));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('English stays left-to-right', (tester) async {
    await _pumpApp(tester, languageCode: 'en');

    final direction = Directionality.of(tester.element(find.text('Home')));
    expect(direction, TextDirection.ltr);
  });

  testWidgets('picking a language switches the UI live', (tester) async {
    await _pumpApp(tester, languageCode: 'en');

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('profile-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();

    // Each language names itself in its own script.
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(find.text('حسابي'), findsWidgets);
    expect(find.text('رصيد الذهب'), findsOneWidget);
  });

  testWidgets('language choice is written to preferences', (tester) async {
    await _pumpApp(tester, languageCode: 'en');

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'ar');
  });

  // -------------------------------------------------------------------- auth

  testWidgets('no session lands on the login screen', (tester) async {
    await _pumpApp(tester, signedIn: false);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    // The shell must not be reachable behind it.
    expect(find.text('Popular Games'), findsNothing);
  });

  testWidgets('a saved session skips login', (tester) async {
    await _pumpApp(tester);

    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('Popular Games'), findsOneWidget);
  });

  testWidgets('empty login shows both field errors', (tester) async {
    await _pumpApp(tester, signedIn: false);

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('a malformed email is rejected', (tester) async {
    await _pumpApp(tester, signedIn: false);

    await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.text("That doesn't look like an email address"),
      findsOneWidget,
    );
  });

  testWidgets('a short password is rejected', (tester) async {
    await _pumpApp(tester, signedIn: false);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'short');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('At least 8 characters'), findsOneWidget);
  });

  testWidgets('valid credentials sign in and reveal the app', (tester) async {
    await _pumpApp(tester, signedIn: false);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Popular Games'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNotNull);
  });

  testWidgets('signup requires the terms checkbox', (tester) async {
    await _pumpApp(tester, signedIn: false);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'alex');
    await tester.enterText(fields.at(1), 'alex@example.com');
    await tester.enterText(fields.at(2), 'correct-horse');
    await tester.enterText(fields.at(3), 'correct-horse');
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Please accept the terms to continue'), findsOneWidget);
    expect(find.text('Popular Games'), findsNothing);
  });

  testWidgets('signup searches countries and saves the selected country', (
    tester,
  ) async {
    String? submittedCountry;
    final server = MockClient((request) async {
      if (request.url.path.endsWith('/room-country-catalog')) {
        return _json({
          'countries': [
            {
              'code': 'JO',
              'name_en': 'Jordan',
              'name_ar': 'الأردن',
              'room_count': 0,
            },
            {
              'code': 'AE',
              'name_en': 'United Arab Emirates',
              'name_ar': 'الإمارات العربية المتحدة',
              'room_count': 0,
            },
          ],
        });
      }
      if (request.url.path.endsWith('/register')) {
        submittedCountry = jsonDecode(request.body)['country_code'] as String?;
        return _json({
          'token': 'server-token',
          'user': {..._user, 'country_code': submittedCountry},
        }, 201);
      }
      return _json({'message': 'ok'});
    });
    await _pumpApp(tester, signedIn: false, server: server);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'alex');
    await tester.enterText(fields.at(1), 'alex@example.com');
    await tester.enterText(fields.at(2), 'correct-horse');
    await tester.enterText(fields.at(3), 'correct-horse');
    await tester.tap(find.text('Your country'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'jordan');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jordan'));
    await tester.pumpAndSettle();
    final terms = find.text(
      'I agree to the Terms of Service and Privacy Policy',
    );
    await tester.ensureVisible(terms);
    await tester.tap(terms);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create Account').last);
    await tester.tap(find.text('Create Account').last);
    await tester.pumpAndSettle();
    expect(submittedCountry, 'JO');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_country_code'), 'JO');
  });

  testWidgets('mismatched passwords are caught', (tester) async {
    await _pumpApp(tester, signedIn: false);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), 'correct-horse');
    await tester.enterText(fields.at(3), 'different-horse');
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text("Passwords don't match"), findsOneWidget);
  });

  testWidgets('sign out returns to the login screen', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('profile-settings')));
    await tester.pumpAndSettle();
    final signOut = find.text('Sign out');
    await tester.scrollUntilVisible(
      signOut,
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('profile-settings-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
  });

  testWidgets('auth screens translate to Arabic', (tester) async {
    await _pumpApp(tester, languageCode: 'ar', signedIn: false);

    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsWidgets);

    final direction = Directionality.of(
      tester.element(find.text('مرحباً بعودتك')),
    );
    expect(direction, TextDirection.rtl);
  });

  // ------------------------------------------------------- server responses

  testWidgets('stores the token the server issued', (tester) async {
    await _pumpApp(tester, signedIn: false);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), 'server-token');
    // The public id from the server, not a locally invented one.
    expect(prefs.getString('auth_public_id'), '567185');
  });

  testWidgets('shows the server message when credentials are rejected', (
    tester,
  ) async {
    final rejecting = MockClient(
      (_) async => _json({
        'message': 'These credentials do not match our records.',
        'errors': {
          'email': ['These credentials do not match our records.'],
        },
      }, 422),
    );

    await _pumpApp(tester, signedIn: false, server: rejecting);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'wrong-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.text('These credentials do not match our records.'),
      findsOneWidget,
    );
    // Still on the login screen.
    expect(find.text('Popular Games'), findsNothing);
  });

  testWidgets('shows a translated message when the server is unreachable', (
    tester,
  ) async {
    final dead = MockClient((_) async => throw const SocketFailure());

    await _pumpApp(tester, signedIn: false, server: dead);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.text("Can't reach the server. Check your connection and try again."),
      findsOneWidget,
    );
  });

  testWidgets('a network failure on sign out still signs the user out', (
    tester,
  ) async {
    final dead = MockClient((_) async => throw const SocketFailure());

    await _pumpApp(tester, server: dead);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('profile-settings')));
    await tester.pumpAndSettle();
    final signOut = find.text('Sign out');
    await tester.scrollUntilVisible(
      signOut,
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('profile-settings-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();

    // Refusing to sign out because the server is down would trap the user.
    expect(find.text('Welcome back'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
  });

  testWidgets('profile shows the account the server returned', (tester) async {
    await _pumpApp(tester, signedIn: false);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('ID: 567185'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-open-details')), findsOneWidget);
    await _scrollProfileTo(tester, find.text('Profile visitors'));
    expect(
      tester.getTopLeft(find.text('Top Up')).dy,
      lessThan(tester.getTopLeft(find.text('Profile visitors')).dy),
    );
    await _scrollProfileTo(tester, find.text('Relationships'));
    expect(find.text('Relationships'), findsOneWidget);
  });

  testWidgets('profile shows the accepted friends count beside follow stats', (
    tester,
  ) async {
    final server = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return _json({'token': 'server-token', 'user': _user});
      }
      if (request.url.path.endsWith('/profiles/567185')) {
        return _json({
          'profile': {..._user, 'is_me': true},
        });
      }
      if (request.url.path.endsWith('/friends')) {
        return _json({
          'friends': [
            for (var id = 1; id <= 3; id++)
              {'id': '$id', 'name': 'Friend $id', 'level': 1},
          ],
        });
      }
      return _json({'message': 'ok'});
    });
    await _pumpApp(tester, signedIn: false, server: server);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-my-following')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-open-details')));
    await tester.pumpAndSettle();
    expect(find.text('ID: 567185'), findsOneWidget);

    expect(find.text('3'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('public-profile-friends')),
        matching: find.text('Friends'),
      ),
      findsOneWidget,
    );
    expect(find.text('Following'), findsOneWidget);
    expect(find.text('Followers'), findsOneWidget);
  });

  testWidgets('avatar opens the saved profile cover and editing controls', (
    tester,
  ) async {
    const bannerUrl = 'https://example.test/storage/banners/cover.png';
    final server = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return _json({'token': 'server-token', 'user': _user});
      }
      if (request.url.path.endsWith('/profiles/567185')) {
        return _json({
          'profile': {..._user, 'is_me': true, 'banner_url': bannerUrl},
        });
      }
      if (request.url.path.endsWith('/friends')) {
        return _json({'friends': []});
      }
      return _json({'message': 'ok'});
    });
    await _pumpApp(tester, signedIn: false, server: server);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileBanner), findsNothing);
    await tester.tap(find.byKey(const ValueKey('profile-open-details')));
    await tester.pumpAndSettle();
    final cover = find.byType(ProfileBanner);
    expect(tester.widget<ProfileBanner>(cover).imageUrl, bannerUrl);
    expect(
      tester
          .widget<GestureDetector>(
            find.byKey(const ValueKey('profile-hero-banner-edit')),
          )
          .onTap,
      isNotNull,
    );

    await tester.tap(find.byKey(const ValueKey('profile-edit')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('reopening Profile refreshes the Gold balance', (tester) async {
    var balance = 0;
    final server = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return _json({'token': 'server-token', 'user': _user});
      }
      if (request.url.path.endsWith('/profiles/567185')) {
        return _json({
          'profile': {
            ..._user,
            'coin_balance': balance,
            'followers_count': 0,
            'following_count': 0,
            'is_me': true,
          },
        });
      }
      return _json({'message': 'ok'});
    });
    await _pumpApp(tester, signedIn: false, server: server);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'alex@example.com');
    await tester.enterText(fields.last, 'correct-horse');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsWidgets);

    balance = 5;
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('5'), findsOneWidget);
  });
}

/// Stands in for the socket errors `package:http` throws when nothing is
/// listening. The client treats any transport-level throw the same way.
class SocketFailure implements Exception {
  const SocketFailure();
}
