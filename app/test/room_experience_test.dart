import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_colors.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_seat_layout.dart';
import 'package:room_play/features/rooms/seat_microphone_badge.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/avatar.dart';

class ExperienceServer {
  ExperienceServer(this.type, this.me) {
    if (type == 'courtroom') {
      people.add({'id': '555555', 'name': 'Layla', 'level': 7});
    }
  }
  final String type, me;
  final requests = <http.Request>[];
  String? groom = '111111', bride = '333333';
  int version = 1;
  int? lockedSeat;
  final lockedMicrophones = <int>{};
  int? mySeat;
  final extraChat = <Map<String, dynamic>>[];
  Map<String, dynamic>? speakerInvitation;
  bool acceptedSpeaker = false;
  Map<String, String?> courtRoles = {
    'judge': '111111',
    'lawyer_one': '222222',
    'lawyer_two': '333333',
    'defendant': '444444',
    'witness': '555555',
    'claimant': null,
  };
  final people = <Map<String, dynamic>>[
    {'id': '111111', 'name': 'Ashraf', 'is_host': true, 'level': 12},
    {'id': '222222', 'name': 'Omar', 'level': 8},
    {'id': '333333', 'name': 'Sara', 'level': 15},
    {'id': '444444', 'name': 'ظافر', 'level': 9},
  ];
  Map<String, dynamic> get room => {
    'id': '123456',
    'name': type == 'wedding' ? 'A night to remember' : 'Movie night',
    'room_type': type,
    if (type == 'courtroom')
      'courtroom': courtRoles.map(
        (role, id) => MapEntry(
          role,
          id == null ? null : people.firstWhere((user) => user['id'] == id),
        ),
      ),
    'host': people.first,
    'members': people,
    'member_count': people.length,
    'state_version': version,
    'music_revision': 0,
    'wedding': {
      'groom': groom == null
          ? null
          : people.firstWhere((u) => u['id'] == groom),
      'bride': bride == null
          ? null
          : people.firstWhere((u) => u['id'] == bride),
    },
    'seats': [
      for (var i = 1; i <= 10; i++)
        {
          'position': i,
          if (lockedSeat == i) 'is_locked': true,
          'mic_locked': lockedMicrophones.contains(i),
          if (mySeat == i)
            'user': {
              ...people.firstWhere((user) => user['id'] == me),
              'mic_muted': true,
            },
          if (acceptedSpeaker && i == 1)
            'user': {...people[1], 'mic_muted': true},
          if (type != 'courtroom' && i == 2 && bride == '333333')
            'user': people[2],
        },
    ],
  };
  Future<http.Response> respond(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    Object body = {
      'room': room,
      'data': room,
      'requests': [],
      'games': [],
      'tracks': [],
      'notifications': [],
      if (speakerInvitation != null) 'speaker_invitation': speakerInvitation,
    };
    if (path.contains('/speaker-invitations/') && request.method == 'PATCH') {
      acceptedSpeaker = jsonDecode(request.body)['accept'] == true;
      speakerInvitation = null;
      version++;
      body = {'room': room};
    }
    if (path.endsWith('/seats/1') && request.method == 'PUT') {
      mySeat = 1;
      version++;
      body = {'room': room};
    }
    if (path.endsWith('/microphone-lock') && request.method == 'PATCH') {
      final position = int.parse(
        request.url.pathSegments.reversed.elementAt(1),
      );
      if (jsonDecode(request.body)['locked'] == true) {
        lockedMicrophones.add(position);
      } else {
        lockedMicrophones.remove(position);
      }
      version++;
      body = {'room': room};
    }
    if (path.endsWith('/messages')) {
      body = {
        'messages': [
          {
            'id': '1',
            'text': 'Welcome, everyone!',
            'type': 'text',
            'sender': people.first,
          },
          {
            'id': '2',
            'text': 'أهلاً وسهلاً بالأصدقاء',
            'type': 'text',
            'sender': people.last,
          },
          {
            'id': '3',
            'text': 'Ready for tonight?',
            'type': 'text',
            'sender': people[1],
          },
          ...extraChat,
        ],
      };
    }
    if (path.endsWith('/reward')) body = {'available': false, 'reward': 5};
    if (path.endsWith('/courtroom') && request.method == 'PATCH') {
      courtRoles = (jsonDecode(request.body)['roles'] as Map)
          .cast<String, String?>();
      version++;
      body = {'room': room};
    }
    if (path.endsWith('/wedding')) {
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      groom = input['groom_id'] as String?;
      bride = input['bride_id'] as String?;
      version++;
      body = {'room': room};
    }
    return http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

Future<ExperienceServer> pumpExperience(
  WidgetTester t,
  String language,
  String type, {
  bool owner = false,
  bool light = false,
  double width = 390,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final me = owner ? '111111' : '222222';
  SharedPreferences.setMockInitialValues({
    'auth_token': 'token',
    'auth_public_id': me,
    'auth_name': owner ? 'Ashraf' : 'Omar',
    'room_welcome_seen_${me}_123456': true,
  });
  final server = ExperienceServer(type, me);
  final auth = AuthController(
    api: ApiClient(httpClient: MockClient(server.respond)),
  );
  await auth.restore();
  addTearDown(auth.dispose);
  await t.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: light ? AppTheme.light : AppTheme.dark,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RoomScreen(room: Room.fromJson(server.room, currentUserId: me)),
      ),
    ),
  );
  await t.pumpAndSettle();
  return server;
}

void main() {
  test('room type layouts use the same row counts as their previews', () {
    expect(roomSeatRowSizes(10, type: 'wedding'), [2, 4, 4]);
    expect(roomSeatRowSizes(6, type: 'wedding'), [2, 4]);
    expect(roomSeatRowSizes(10, type: 'cinema'), [4, 4, 2]);
    expect(roomSeatRowSizes(4, type: 'cinema'), [4]);
  });
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets(
        'wedding has two role seats, audience and unobscured chat $language light=$light',
        (t) async {
          await pumpExperience(
            t,
            language,
            'wedding',
            light: light,
            width: 320,
          );
          expect(
            find.byKey(const ValueKey('wedding-groom-seat')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('wedding-bride-seat')),
            findsOneWidget,
          );
          final groomAvatar = find.descendant(
            of: find.byKey(const ValueKey('wedding-groom-seat')),
            matching: find.byType(AvatarCircle),
          );
          expect(t.widget<AvatarCircle>(groomAvatar).user.id, '111111');
          final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
          expect(find.text(l.roomWeddingTitle), findsNothing);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
      testWidgets(
        'cinema screen is above the audience seats $language light=$light',
        (t) async {
          await pumpExperience(t, language, 'cinema', light: light, width: 320);
          final screen = find.byKey(const ValueKey('cinema-screen'));
          final seats = find.byKey(const ValueKey('room-seat-grid'));
          expect(screen, findsOneWidget);
          expect(seats, findsOneWidget);
          expect(
            t.getBottomLeft(screen).dy,
            lessThanOrEqualTo(t.getTopLeft(seats).dy),
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
    testWidgets(
      'wedding managers can choose roles without auto-seating anyone $language',
      (t) async {
        final server = await pumpExperience(
          t,
          language,
          'wedding',
          owner: true,
        );
        await t.tap(find.byKey(const ValueKey('wedding-manage')));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        await t.tap(find.byKey(const ValueKey('wedding-role-bride-333333')));
        await t.pumpAndSettle();
        await t.tap(find.text('Omar').last);
        await t.pumpAndSettle();
        await t.tap(find.text(l.engagementSave));
        await t.pumpAndSettle();
        expect(server.bride, '222222');
        expect(
          server.requests.where((r) => r.url.path.endsWith('/wedding')),
          hasLength(1),
        );
        expect(
          server.requests.where((r) => r.url.path.contains('/seats/')),
          isEmpty,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('older room messages stay reachable without expanding the chat', (
    t,
  ) async {
    final server = await pumpExperience(t, 'en', 'normal');
    server.extraChat.addAll([
      for (var id = 4; id <= 30; id++)
        {
          'id': '$id',
          'text': 'Message $id',
          'type': 'text',
          'sender': server.people.first,
        },
    ]);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    final chat = find.byKey(const ValueKey('room-chat-history-all'));
    expect(find.text('Message 30'), findsOneWidget);
    expect(find.text('Message 12'), findsNothing);
    // Pull down to read back, then return: nothing vanishes or fades again.
    await t.scrollUntilVisible(
      find.text('Message 12'),
      80,
      scrollable: find.descendant(of: chat, matching: find.byType(Scrollable)),
    );
    await t.ensureVisible(find.text('Message 12'));
    await t.pumpAndSettle();
    expect(find.text('Message 12').hitTestable(), findsOneWidget);
    final fade = t.widget<Opacity>(
      find
          .ancestor(of: find.text('Message 12'), matching: find.byType(Opacity))
          .first,
    );
    expect(fade.opacity, 1);
    await t.tap(find.byKey(const ValueKey('room-chat-expand-toggle')));
    await t.pumpAndSettle();
    expect(t.widget<ListView>(chat).semanticChildCount, 30);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('room owner can take a seat that they locked', (t) async {
    final server = await pumpExperience(t, 'en', 'normal', owner: true);
    server.lockedSeat = 1;
    server.version++;
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
    await t.tap(find.byKey(const ValueKey('room-seat-1')));
    await t.pumpAndSettle();
    await t.tap(find.text(l.roomTakeSeat));
    await t.pumpAndSettle();
    expect(server.mySeat, 1);
    expect(server.lockedSeat, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('owner invites a waiting member to speak from the room', (
    t,
  ) async {
    final server = await pumpExperience(t, 'en', 'normal', owner: true);
    final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
    await t.longPress(find.byKey(const ValueKey('room-waiting-222222')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('room-invite-speaker')));
    await t.pumpAndSettle();
    expect(
      server.requests.where(
        (request) =>
            request.method == 'POST' &&
            request.url.path.endsWith('/speaker-invitations/222222'),
      ),
      hasLength(1),
    );
    expect(find.text(l.roomSpeakerInviteSent), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  for (final (type, seatKey, position) in [
    ('normal', 'room-seat-3', 3),
    ('cinema', 'room-seat-3', 3),
    ('courtroom', 'courtroom-seat-lawyer_one', 2),
    ('wedding', 'wedding-bride-seat', 2),
  ]) {
    testWidgets('a seat mic lock is shown on the $type seat itself', (t) async {
      final server = await pumpExperience(t, 'ar', type, owner: true);
      if (type == 'wedding') {
        server.bride = null;
        server.version++;
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
      }
      final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
      final seat = find.byKey(ValueKey(seatKey));
      final badge = find.descendant(
        of: seat,
        matching: find.byType(SeatMicrophoneBadge),
      );
      final lockAction = find.byKey(ValueKey('room-seat-mic-lock-$position'));
      expect(badge, findsNothing);
      await t.longPress(seat);
      await t.pumpAndSettle();
      expect(find.text(l.roomLockMicrophone), findsOneWidget);
      await t.tap(lockAction);
      await t.pumpAndSettle();
      expect(server.lockedMicrophones, {position});
      expect(badge, findsOneWidget);
      expect(t.getRect(seat).contains(t.getCenter(badge)), isTrue);
      await t.longPress(seat);
      await t.pumpAndSettle();
      expect(find.text(l.roomUnlockMicrophone), findsOneWidget);
      await t.tap(lockAction);
      await t.pumpAndSettle();
      expect(server.lockedMicrophones, isEmpty);
      expect(badge, findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  }

  for (final accept in [true, false]) {
    testWidgets(
      'room speaker invite can be ${accept ? 'accepted' : 'ignored'}',
      (t) async {
        final server = await pumpExperience(t, 'ar', 'normal', width: 320);
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        server.speakerInvitation = {
          'token': 'invitation-one',
          'invited_by': 'Ashraf',
        };
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(find.text(l.roomSpeakerInviteTitle), findsOneWidget);
        await t.tap(
          find.text(accept ? l.roomSpeakerAccept : l.roomSpeakerIgnore),
        );
        await t.pumpAndSettle();
        expect(server.acceptedSpeaker, accept);
        final requests = server.requests.where(
          (request) =>
              request.url.path.endsWith('/speaker-invitations/invitation-one'),
        );
        expect(requests, hasLength(1));
        expect(jsonDecode(requests.single.body)['accept'], accept);
        final muted = find.descendant(
          of: find.byKey(const ValueKey('room-mic-toggle')),
          matching: find.byIcon(Icons.mic_off_rounded),
        );
        // Only someone on a seat has a microphone button, and it starts muted.
        for (var refresh = 0; refresh < 2; refresh++) {
          expect(muted, accept ? findsOneWidget : findsNothing);
          if (accept) {
            expect(t.widget<Icon>(muted).color, AppColors.danger);
          }
          await t.pump(const Duration(seconds: 2));
          await t.pumpAndSettle();
        }
        expect(
          server.requests.where((r) => r.url.path.endsWith('/microphone')),
          isEmpty,
        );
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(find.text(l.roomSpeakerInviteTitle), findsNothing);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
