import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/engagement_repository.dart';
import 'package:room_play/data/group_chat_repository.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/wallet_repository.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/messages/conversation_screen.dart';
import 'package:room_play/features/messages/group_editor_screen.dart';
import 'package:room_play/features/profile/cosmetics_screen.dart';
import 'package:room_play/features/profile/daily_missions_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/widgets/avatar.dart';

Map<String, dynamic> missionFixture({bool claimed = false}) => {
  'streak': claimed ? 4 : 3,
  'balance': claimed ? 25 : 20,
  'resets_at': '2026-11-07T00:00:00Z',
  'missions': [
    {
      'key': 'check_in',
      'target': 1,
      'progress': 1,
      'gold': 5,
      'claimed': claimed,
    },
    {
      'key': 'play_game',
      'target': 1,
      'progress': 1,
      'gold': 10,
      'claimed': false,
    },
    {
      'key': 'play_three',
      'target': 3,
      'progress': 1,
      'gold': 20,
      'claimed': false,
    },
  ],
};

Map<String, dynamic> cosmeticFixture({String? equipped}) => {
  'equipped': equipped,
  'items': [
    for (final (key, en, ar, style, metric, target, progress) in [
      (
        'violet_orbit',
        'Violet Orbit',
        'مدار بنفسجي',
        'violet',
        'check_ins',
        1,
        1,
      ),
      ('aqua_wave', 'Aqua Wave', 'الموجة الزرقاء', 'aqua', 'check_ins', 3, 1),
      ('gold_crown', 'Golden Crown', 'التاج الذهبي', 'gold', 'games', 10, 3),
      ('rose_bloom', 'Rose Bloom', 'زهرة الورد', 'rose', 'friends', 5, 2),
    ])
      {
        'key': key,
        'name_en': en,
        'name_ar': ar,
        'style': style,
        'metric': metric,
        'target': target,
        'progress': progress,
        'owned': key == equipped,
        'available': progress >= target,
      },
  ],
};

http.Response engagementResponse(Object body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Future<void> pumpEngagement(
  WidgetTester t,
  Widget screen,
  String language, {
  bool light = false,
  double width = 360,
  Future<http.Response> Function(http.Request)? handler,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  var claimed = false;
  String? equipped;
  final api = ApiClient(
    httpClient: MockClient(
      handler ??
          (request) async {
            final path = request.url.path;
            if (path.contains('daily-missions')) {
              if (request.method == 'POST') claimed = true;
              return engagementResponse(missionFixture(claimed: claimed));
            }
            if (path.contains('/cosmetics')) {
              if (request.method == 'PUT') equipped = 'violet_orbit';
              if (request.method == 'DELETE') equipped = null;
              return engagementResponse(cosmeticFixture(equipped: equipped));
            }
            if (path == '/api/friends') {
              return engagementResponse({
                'friends': [
                  {'id': '222222', 'name': 'Sara', 'avatar_frame': 'aqua'},
                  {'id': '333333', 'name': 'عمر', 'avatar_frame': 'gold'},
                ],
              });
            }
            return engagementResponse({});
          },
    ),
  );
  final auth = AuthController(api: api);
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
        home: screen,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final lang in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets('claim reward and display progress in $lang light=$light', (
        t,
      ) async {
        await pumpEngagement(
          t,
          const DailyMissionsScreen(),
          lang,
          light: light,
          width: 320,
        );
        await t.tap(find.byKey(const ValueKey('claim-check_in')));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(
          t.element(find.byType(DailyMissionsScreen)),
        );
        expect(find.text(l.dailyClaimed), findsOneWidget);
        expect(find.text(l.dailyRewardClaimed), findsOneWidget);
        final button = t.widget<FilledButton>(
          find.byKey(const ValueKey('claim-check_in')),
        );
        expect(button.onPressed, isNull);
        expect(t.takeException(), isNull);
      });
      testWidgets(
        'collection locks unearned frames and equips earned frame in $lang light=$light',
        (t) async {
          await pumpEngagement(
            t,
            const CosmeticsScreen(),
            lang,
            light: light,
            width: 320,
          );
          final locked = find.descendant(
            of: find.byKey(const ValueKey('cosmetic-aqua_wave')),
            matching: find.byType(FilledButton),
          );
          expect(t.widget<FilledButton>(locked).onPressed, isNull);
          final equip = find.descendant(
            of: find.byKey(const ValueKey('cosmetic-violet_orbit')),
            matching: find.byType(FilledButton),
          );
          await t.tap(equip);
          await t.pumpAndSettle();
          final l = AppLocalizations.of(
            t.element(find.byType(CosmeticsScreen)),
          );
          expect(find.text(l.cosmeticsEquipped), findsOneWidget);
          await t.tap(find.text(l.cosmeticsRemove));
          await t.pumpAndSettle();
          expect(find.text(l.cosmeticsEquipped), findsNothing);
          expect(t.takeException(), isNull);
        },
      );
    }
    testWidgets('group creation requires a name and chosen friend in $lang', (
      t,
    ) async {
      await pumpEngagement(t, const GroupEditorScreen(), lang, width: 320);
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('group-save')))
            .onPressed,
        isNull,
      );
      await t.enterText(find.byKey(const ValueKey('group-name')), 'Game night');
      await t.tap(find.byKey(const ValueKey('group-friend-222222')));
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('group-save')))
            .onPressed,
        isNotNull,
      );
      expect(t.takeException(), isNull);
    });
  }

  test('confirmed rewards publish account-scoped balance and frames', () async {
    final api = ApiClient(
      httpClient: MockClient(
        (r) async => engagementResponse(
          r.url.path.contains('daily-missions')
              ? missionFixture(claimed: true)
              : cosmeticFixture(equipped: 'violet_orbit'),
        ),
      ),
    );
    addTearDown(api.close);
    final repository = EngagementRepository(api, userId: '111111');
    await repository.claim('check_in');
    expect(WalletRepository.balanceChanges.value, (
      userId: '111111',
      balance: 25,
    ));
    await repository.equip('violet_orbit');
    expect(CosmeticFrames.changes.value, (userId: '111111', style: 'violet'));
    CosmeticFrames.changes.value = null;
    WalletRepository.balanceChanges.value = null;
  });

  testWidgets('group sends immediately and polls the group endpoint', (
    t,
  ) async {
    final paths = <String>[];
    final sent = Completer<http.Response>();
    await pumpEngagement(
      t,
      const ConversationScreen(
        conversation: Conversation(
          id: '9',
          name: 'Game night',
          preview: '',
          time: '',
          isGroup: true,
        ),
      ),
      'en',
      handler: (request) async {
        paths.add(request.url.path);
        if (request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['client_id'], matches(RegExp(r'^[a-f0-9-]{36}$')));
          return sent.future;
        }
        return engagementResponse({'messages': []});
      },
    );
    await t.enterText(find.byType(TextField), 'Ready to play?');
    await t.tap(find.byIcon(Icons.send_rounded));
    await t.pump();
    expect(find.text('Ready to play?'), findsOneWidget);
    sent.complete(
      engagementResponse({
        'message': {
          'id': '1',
          'text': 'Ready to play?',
          'sender': {'id': '111111', 'name': 'Me'},
        },
      }, 201),
    );
    await t.pumpAndSettle();
    expect(find.text('Ready to play?'), findsOneWidget);
    expect(paths, contains('/api/group-conversations/9/messages'));
    expect(paths, isNot(contains('/api/conversations/9')));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('frame equipment applies only to matching account', (t) async {
    CosmeticFrames.publish('111111', 'gold');
    await t.pumpWidget(
      MaterialApp(
        home: Row(
          children: const [
            AvatarCircle(
              user: AppUser(id: '111111', name: 'Me'),
            ),
            AvatarCircle(
              user: AppUser(id: '222222', name: 'Other'),
            ),
          ],
        ),
      ),
    );
    final painters = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.foregroundPainter)
        .whereType<AvatarFramePainter>()
        .toList();
    expect(painters.length, 1);
    expect(painters.single.style, 'gold');
    CosmeticFrames.changes.value = null;
  });

  test('group request IDs are distinct UUIDs', () {
    final ids = List.generate(100, (_) => groupMessageRequestId());
    expect(ids.toSet().length, 100);
    expect(
      ids.every(
        (id) => RegExp(
          r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
        ).hasMatch(id),
      ),
      isTrue,
    );
  });
}
