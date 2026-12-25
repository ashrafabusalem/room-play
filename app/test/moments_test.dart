import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/moments/moments_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'moments $language: publish, like, comment immediately and following',
      (t) async {
        SharedPreferences.setMockInitialValues({});
        Map<String, dynamic>? post;
        final comments = <Map<String, dynamic>>[];
        var sends = 0;
        final api = ApiClient(
          httpClient: MockClient((r) async {
            dynamic body;
            final path = r.url.path;
            if (path.endsWith('/comments')) {
              if (r.method == 'POST') {
                sends++;
                final input = jsonDecode(r.body) as Map<String, dynamic>;
                final parent = input['parent_id'] == null
                    ? null
                    : comments.firstWhere((c) => c['id'] == input['parent_id']);
                comments.insert(0, {
                  'id': sends,
                  'author': {'id': '123456', 'name': 'Ashraf'},
                  'body': input['body'],
                  'is_mine': true,
                  'thread_root_id': parent == null
                      ? sends
                      : parent['thread_root_id'],
                  'reply_to': parent == null
                      ? null
                      : {
                          'id': parent['id'],
                          'author': {'id': '123456', 'name': 'Ashraf'},
                          'body': parent['body'],
                        },
                });
                post!['comments_count'] = comments.length;
                body = {'comment': comments.first};
              } else {
                body = {'comments': comments, 'next_cursor': null};
              }
            } else if (path.endsWith('/like')) {
              post!['liked'] = r.method == 'PUT';
              post!['likes_count'] = r.method == 'PUT' ? 1 : 0;
              body = {'post': post};
            } else if (r.method == 'PATCH') {
              post!['caption'] = jsonDecode(r.body)['caption'];
              body = {'post': post};
            } else if (r.method == 'POST') {
              post = {
                'id': 1,
                'author': {'id': '123456', 'name': 'Ashraf'},
                'caption': jsonDecode(r.body)['caption'],
                'image_url': null,
                'created_at': '2026-09-21T10:00:00Z',
                'is_mine': true,
                'liked': false,
                'likes_count': 0,
                'comments_count': 0,
              };
              body = {'post': post};
            } else {
              body = {
                'posts':
                    post == null || r.url.queryParameters['feed'] == 'following'
                    ? []
                    : [post],
                'next_cursor': null,
              };
            }
            return http.Response(
              jsonEncode(body),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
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
              home: const MomentsScreen(),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(MomentsScreen)));
        expect(find.text(l.momentsEmpty), findsOneWidget);
        expect(find.text(l.momentsCaption), findsNothing);
        expect(find.byTooltip(l.momentsNew), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.byIcon(Icons.add_rounded), findsOneWidget);
        await t.tap(find.byTooltip(l.momentsNew));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'A happy moment لحظة جميلة');
        await t.pump();
        await t.tap(find.text(l.momentsPublish));
        await t.pumpAndSettle();
        expect(post, isNotNull);
        expect(find.byType(TextField), findsNothing);
        expect(find.text('A happy moment لحظة جميلة'), findsOneWidget);
        expect(find.text(l.momentsCaption), findsNothing);
        expect(find.byTooltip(l.momentsNew), findsOneWidget);
        await t.tap(find.byTooltip(l.momentsOptions));
        await t.pumpAndSettle();
        await t.tap(find.text(l.momentsEdit));
        await t.pumpAndSettle();
        await t.enterText(
          find.byKey(const ValueKey('moment-edit-caption')),
          'Edited post',
        );
        await t.tap(find.text(l.momentsSave));
        await t.pumpAndSettle();
        expect(find.text('Edited post'), findsOneWidget);
        expect(post!['caption'], 'Edited post');
        await t.tap(find.byKey(const ValueKey('moment-like-1')));
        await t.pump();
        expect(find.byTooltip(l.momentsUnlike), findsOneWidget);
        await t.pumpAndSettle();
        expect(find.byTooltip(l.momentsUnlike), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('moment-like-1')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        await t.tap(find.byKey(const ValueKey('moment-comments-1')));
        await t.pumpAndSettle();
        t.view.viewInsets = const FakeViewPadding(bottom: 280);
        addTearDown(t.view.resetViewInsets);
        await t.pumpAndSettle();
        expect(
          t.getRect(find.byType(TextField)).bottom,
          lessThanOrEqualTo(
            (t.view.physicalSize.height - 280) / t.view.devicePixelRatio,
          ),
        );
        await t.enterText(find.byType(TextField), 'Hello مرحبا');
        await t.tap(find.byTooltip(l.momentsSend));
        await t.pumpAndSettle();
        expect(find.text('Hello مرحبا'), findsOneWidget);
        expect(sends, 1);
        expect(
          t.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        await t.tap(find.byTooltip(l.momentsReply));
        await t.pumpAndSettle();
        expect(find.text(l.momentsReplyTo('Ashraf')), findsOneWidget);
        await t.enterText(find.byType(TextField), 'A reply');
        await t.tap(find.byTooltip(l.momentsSend));
        await t.pumpAndSettle();
        expect(sends, 2);
        expect(find.text('A reply'), findsOneWidget);
        final rootRect = t.getRect(
          find.descendant(
            of: find.byKey(const ValueKey('moment-comment-1')),
            matching: find.byType(ListTile),
          ),
        );
        final replyRect = t.getRect(
          find.descendant(
            of: find.byKey(const ValueKey('moment-comment-2')),
            matching: find.byType(ListTile),
          ),
        );
        if (language == 'ar') {
          expect(replyRect.right, lessThan(rootRect.right));
        } else {
          expect(replyRect.left, greaterThan(rootRect.left));
        }
        await t.tap(
          find.descendant(
            of: find.byKey(const ValueKey('moment-comment-2')),
            matching: find.byTooltip(l.momentsReply),
          ),
        );
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'Nested reply');
        await t.tap(find.byTooltip(l.momentsSend));
        await t.pumpAndSettle();
        expect(sends, 3);
        expect(find.text('Nested reply'), findsOneWidget);
        final nestedRect = t.getRect(
          find.descendant(
            of: find.byKey(const ValueKey('moment-comment-3')),
            matching: find.byType(ListTile),
          ),
        );
        if (language == 'ar') {
          expect(nestedRect.right, replyRect.right);
        } else {
          expect(nestedRect.left, replyRect.left);
        }
        t.view.resetViewInsets();
        await t.pumpAndSettle();
        await t.tap(find.byType(BackButton));
        await t.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('moment-comments-1')),
            matching: find.text('3'),
          ),
          findsOneWidget,
        );
        await t.tap(find.text(l.momentsFollowing));
        await t.pumpAndSettle();
        expect(find.text(l.momentsFollowingEmpty), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('failed publish retains draft and retries the same request id', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final ids = <String>[];
    final api = ApiClient(
      httpClient: MockClient((r) async {
        if (r.method == 'POST') {
          ids.add(jsonDecode(r.body)['request_id']);
          return http.Response('{"message":"offline"}', 500);
        }
        return http.Response('{"posts":[],"next_cursor":null}', 200);
      }),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await t.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const MomentsScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Share a moment'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Keep my draft');
    await t.pump();
    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    expect(find.text('Keep my draft'), findsOneWidget);
    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    expect(ids.length, 2);
    expect(ids[0], ids[1]);
    expect(t.takeException(), isNull);
  });
}
