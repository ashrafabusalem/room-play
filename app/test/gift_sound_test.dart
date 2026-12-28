import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_effect_settings.dart';
import 'package:room_play/features/rooms/room_gift_sound.dart';
import 'package:room_play/features/rooms/room_video_gift.dart';

import 'dragon_gift_test.dart' show DragonRoomServer, flushDragonFrame;
import 'room_polish_test.dart' show openPolishedRoom;

class _FakePlayer extends Fake implements AudioPlayer {
  final calls = <String>[];
  Completer<void>? loading;
  AudioContext? context;

  @override
  PlayerState state = PlayerState.stopped;

  @override
  Future<void> setAudioContext(AudioContext ctx) async => context = ctx;

  @override
  Future<void> setReleaseMode(ReleaseMode mode) async {}

  @override
  Future<void> setSourceAsset(String path, {String? mimeType}) async {
    calls.add(path);
    await loading?.future;
  }

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> dispose() async => calls.add('dispose');
}

void main() {
  late List<_FakePlayer> players;
  final settings = RoomEffectSettings.instance;

  setUp(() {
    players = [];
    RoomGiftSound.playerFactory = () {
      players.add(_FakePlayer());
      return players.last;
    };
  });
  final silent = RoomGiftSound.playerFactory;
  tearDown(() => RoomGiftSound.playerFactory = silent);

  for (final gift in VideoGift.values) {
    testWidgets('${gift.name} has its sound in the app', (t) async {
      await t.runAsync(() async {
        final data = await rootBundle.load('assets/${gift.sound}');
        expect(data.lengthInBytes, greaterThan(20000));
      });
    });
  }

  test('waits with the picture and never plays a second time', () async {
    final sound = RoomGiftSound(VideoGift.lion);
    await sound.start();
    final player = players.single;
    expect(player.calls, ['gifts/lion.m4a', 'resume']);
    expect(player.context!.android.audioFocus, AndroidAudioFocus.none);
    sound
      ..hold(true)
      ..hold(false);
    expect(player.calls.skip(2), ['pause', 'resume']);
    player.state = PlayerState.completed;
    sound
      ..hold(true)
      ..hold(false)
      ..stop()
      ..stop()
      ..hold(false);
    expect(player.calls.skip(4), ['dispose']);
  });

  test('a slow load respects a wait or a stop that came first', () async {
    for (final stopped in [false, true]) {
      final loading = Completer<void>();
      RoomGiftSound.playerFactory = () {
        players.add(_FakePlayer()..loading = loading);
        return players.last;
      };
      final sound = RoomGiftSound(VideoGift.tiger);
      final started = sound.start();
      await pumpEventQueue();
      stopped ? sound.stop() : sound.hold(true);
      loading.complete();
      await started;
      expect(players.last.calls, isNot(contains('resume')));
      if (!stopped) {
        sound.hold(false);
        expect(players.last.calls, contains('resume'));
      }
    }
  });

  test('a phone without audio does not fail', () async {
    RoomGiftSound.playerFactory = () => throw StateError('no audio');
    final sound = RoomGiftSound(VideoGift.eagle);
    await sound.start();
    sound
      ..hold(true)
      ..stop();
  });

  Future<DragonRoomServer> receive(WidgetTester t, String animation) async {
    for (final key in RoomEffectSettings.keys) {
      await settings.set(key, true);
    }
    final server = DragonRoomServer()..animation = animation;
    await openPolishedRoom(t, 'en', fixture: server);
    return server;
  }

  Future<void> arrive(WidgetTester t, DragonRoomServer server) async {
    server.deliver = true;
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(milliseconds: 300));
    await flushDragonFrame(t);
  }

  testWidgets('a gift is heard once, and turning sounds off stops it', (
    t,
  ) async {
    final server = await receive(t, 'dragon');
    await arrive(t, server);
    expect(players.single.calls.take(2), ['gifts/dragon.m4a', 'resume']);
    expect(players.single.calls, isNot(contains('dispose')));
    await settings.set('sounds', false);
    expect(players.single.calls.last, 'dispose');
    await t.pump();
    expect(
      find.byKey(const ValueKey('room-dragon-animation')),
      findsOneWidget,
      reason: 'only the sound goes away',
    );
    await settings.set('sounds', true);
    await t.pumpWidget(const SizedBox());
  });

  for (final key in ['sounds', 'gifts']) {
    testWidgets('nothing is heard with $key off', (t) async {
      final server = await receive(t, 'lion');
      await settings.set(key, false);
      await arrive(t, server);
      expect(players, isEmpty);
      await settings.set(key, true);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('leaving the room stops the sound', (t) async {
    final server = await receive(t, 'lion');
    await arrive(t, server);
    await t.pumpWidget(const SizedBox());
    expect(players.single.calls.last, 'dispose');
  });
}
