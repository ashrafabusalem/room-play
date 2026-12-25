import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_youtube_sync.dart';

class FakeRoomVideo extends RoomYoutubePlayback {
  int position = 0;
  RoomVideoState status = RoomVideoState.paused;
  final seeks = <int>[];
  int plays = 0, pauses = 0;
  Completer<int>? delayedPosition;
  bool fail = false;
  @override
  Future<int> get positionMs async {
    if (fail) throw StateError('Player unavailable');
    return delayedPosition?.future ?? position;
  }

  @override
  Future<RoomVideoState> get state async => status;
  @override
  Future<void> seek(int value) async {
    seeks.add(value);
    position = value;
  }

  @override
  Future<void> play() async {
    plays++;
    status = RoomVideoState.playing;
  }

  @override
  Future<void> pause() async {
    pauses++;
    status = RoomVideoState.paused;
  }
}

RoomMusic timeline({
  int revision = 7,
  int position = 0,
  int received = 1000000,
  int server = 60000,
  int changed = 0,
  bool playing = true,
}) => RoomMusic(
  source: 'youtube',
  youtubeId: 'dQw4w9WgXcQ',
  playing: playing,
  positionMs: position,
  revision: revision,
  changedAtMs: changed,
  serverTimeMs: server,
  receivedAtMs: received,
);

void main() {
  test(
    'two participants with different device clocks join the same live position',
    () async {
      final a = FakeRoomVideo(), b = FakeRoomVideo();
      final syncA = RoomYoutubeSynchronizer(
        music: timeline(),
        player: a,
        clock: () => 1005000,
      );
      final syncB = RoomYoutubeSynchronizer(
        music: timeline(received: 5000),
        player: b,
        clock: () => 10000,
      );
      await syncA.sync(force: true);
      await syncB.sync(force: true);
      expect(a.seeks.single, 65000);
      expect(b.seeks.single, 65000);
      expect(a.plays, 1);
      expect(b.plays, 1);
    },
  );
  test(
    'paused playback remains at its shared position across late arrivals',
    () async {
      final video = FakeRoomVideo()..status = RoomVideoState.playing;
      final sync = RoomYoutubeSynchronizer(
        music: timeline(position: 27000, playing: false),
        player: video,
        clock: () => 1999999,
      );
      await sync.sync(force: true);
      expect(video.position, 27000);
      expect(video.pauses, 1);
    },
  );
  test(
    'drift is corrected without repeatedly restarting a synchronized player',
    () async {
      final video = FakeRoomVideo()
        ..position = 59500
        ..status = RoomVideoState.playing;
      final sync = RoomYoutubeSynchronizer(
        music: timeline(),
        player: video,
        clock: () => 1000000,
      );
      await sync.sync();
      expect(video.seeks, isEmpty);
      expect(video.plays, 0);
      video.position = 50000;
      await sync.sync();
      expect(video.seeks, [60000]);
      expect(video.plays, 0);
    },
  );
  test(
    'owner native pause is published with position and expected revision',
    () async {
      var now = 1000000;
      final calls = <(String, int, int)>[];
      final video = FakeRoomVideo();
      final sync = RoomYoutubeSynchronizer(
        music: timeline(),
        player: video,
        clock: () => now,
        onCommand: (action, position, revision) async {
          calls.add((action, position, revision));
          return timeline(
            revision: 8,
            position: position,
            playing: false,
            changed: 61500,
            server: 61500,
            received: now,
          );
        },
      );
      await sync.sync(force: true);
      now += 1500;
      await sync.nativeState(RoomVideoState.paused, 61500);
      expect(calls, [('pause', 61500, 7)]);
      expect(sync.music.playing, isFalse);
    },
  );
  test('viewer local controls never publish room changes', () async {
    final sync = RoomYoutubeSynchronizer(
      music: timeline(),
      player: FakeRoomVideo(),
      clock: () => 1000000,
    );
    await sync.nativeState(RoomVideoState.paused, 1000);
    await sync.observePosition(1000, playing: true);
    await sync.observePosition(90000, playing: true);
    expect(sync.music.revision, 7);
  });
  test('programmatic corrections do not echo back as owner commands', () async {
    var published = 0;
    final sync = RoomYoutubeSynchronizer(
      music: timeline(),
      player: FakeRoomVideo(),
      clock: () => 1000000,
      onCommand: (_, _, _) async {
        published++;
        return null;
      },
    );
    await sync.sync(force: true);
    await sync.nativeState(RoomVideoState.paused, 60000);
    await sync.observePosition(0, playing: true);
    await sync.observePosition(60000, playing: true);
    expect(published, 0);
  });
  test(
    'native seek discontinuity is shared while normal advancement is not',
    () async {
      var now = 1000000;
      final calls = <(String, int)>[];
      final sync = RoomYoutubeSynchronizer(
        music: timeline(),
        player: FakeRoomVideo(),
        clock: () => now,
        onCommand: (action, position, _) async {
          calls.add((action, position));
          return timeline(
            revision: 8,
            position: position,
            changed: 60000,
            server: 60000,
            received: now,
          );
        },
      );
      await sync.observePosition(60000, playing: true);
      now += 1000;
      await sync.observePosition(61000, playing: true);
      expect(calls, isEmpty);
      now += 1000;
      await sync.observePosition(120000, playing: true);
      expect(calls, [('seek', 120000)]);
    },
  );
  test(
    'stale revisions and old samples cannot rewind shared playback',
    () async {
      final sync = RoomYoutubeSynchronizer(
        music: timeline(revision: 9),
        player: FakeRoomVideo(),
      );
      expect(sync.update(timeline(revision: 8)), isFalse);
      expect(sync.update(timeline(revision: 9, server: 59000)), isFalse);
      expect(sync.music.revision, 9);
    },
  );
  test('buffering does not cause an endless seek and play loop', () async {
    final video = FakeRoomVideo()..status = RoomVideoState.buffering;
    final sync = RoomYoutubeSynchronizer(
      music: timeline(),
      player: video,
      clock: () => 1000000,
    );
    await sync.sync();
    await sync.sync();
    expect(video.seeks, isEmpty);
    expect(video.plays, 0);
    video.status = RoomVideoState.playing;
    await sync.sync();
    expect(video.seeks, [60000]);
  });
  test(
    'hidden player pauses locally and catches up when visible again',
    () async {
      var now = 1000000;
      var commands = 0;
      final video = FakeRoomVideo()..status = RoomVideoState.playing;
      final sync = RoomYoutubeSynchronizer(
        music: timeline(),
        player: video,
        clock: () => now,
        onCommand: (_, _, _) async {
          commands++;
          return null;
        },
      );
      sync.visible = false;
      await sync.sync();
      expect(video.pauses, 1);
      expect(commands, 0);
      now += 10000;
      sync.visible = true;
      await sync.sync(force: true);
      expect(video.position, 70000);
      expect(video.plays, 1);
      expect(commands, 0);
    },
  );
  test(
    'slow player operations are serialized and disposal prevents late playback',
    () async {
      final pending = Completer<int>();
      final video = FakeRoomVideo()..delayedPosition = pending;
      final sync = RoomYoutubeSynchronizer(
        music: timeline(),
        player: video,
        clock: () => 1000000,
      );
      final first = sync.sync();
      await Future<void>.delayed(Duration.zero);
      await sync.sync();
      sync.dispose();
      pending.complete(0);
      await first;
      expect(video.seeks, isEmpty);
      expect(video.plays, 0);
    },
  );
  test(
    'player failure is handled and can recover on the next correction',
    () async {
      var errors = 0;
      final video = FakeRoomVideo()..fail = true;
      final sync = RoomYoutubeSynchronizer(
        music: timeline(),
        player: video,
        clock: () => 1000000,
        onError: () => errors++,
      );
      await sync.sync();
      expect(errors, 1);
      video.fail = false;
      await sync.sync();
      expect(video.position, 60000);
    },
  );
}
