import 'dart:async';

import '../../data/models.dart';

enum RoomVideoState { unknown, playing, paused, buffering, ended }

abstract class RoomYoutubePlayback {
  Future<int> get positionMs;
  Future<RoomVideoState> get state;
  Future<void> seek(int positionMs);
  Future<void> play();
  Future<void> pause();
}

/// One server timeline drives every participant, including late arrivals.
/// Native owner controls publish changes; programmatic corrections do not.
class RoomYoutubeSynchronizer {
  RoomYoutubeSynchronizer({
    required RoomMusic music,
    required this.player,
    this.onCommand,
    this.onError,
    int Function()? clock,
    // The public parameter stays named "music"; callers cannot mutate the timeline.
    // ignore: prefer_initializing_formals
  }) : _music = music,
       _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final RoomYoutubePlayback player;
  final Future<RoomMusic?> Function(
    String action,
    int positionMs,
    int revision,
  )?
  onCommand;
  final void Function()? onError;
  final int Function() _clock;
  RoomMusic _music;
  bool visible = true;
  bool _busy = false, _pending = false, _publishing = false, _disposed = false;
  int _ignoreNativeUntil = 0;
  int? _observedPosition, _observedAt;
  RoomMusic get music => _music;

  bool update(RoomMusic incoming) {
    if (incoming.identity != _music.identity ||
        incoming.revision < _music.revision) {
      return false;
    }
    if (incoming.revision == _music.revision &&
        incoming.serverTimeMs < _music.serverTimeMs) {
      return false;
    }
    final changed =
        incoming.revision != _music.revision ||
        incoming.playing != _music.playing ||
        incoming.positionMs != _music.positionMs;
    _music = incoming;
    if (changed) unawaited(sync(force: true));
    return true;
  }

  Future<void> sync({bool force = false}) async {
    if (_disposed || _publishing) return;
    if (_busy) {
      _pending = _pending || force;
      return;
    }
    _busy = true;
    try {
      final state = await player.state;
      if (_disposed) return;
      if (!visible) {
        if (state == RoomVideoState.playing ||
            state == RoomVideoState.buffering) {
          _ignoreNativeUntil = _clock() + 1000;
          await player.pause();
        }
        return;
      }
      if (state == RoomVideoState.buffering && !force) return;
      final actual = await player.positionMs;
      if (_disposed || _publishing) return;
      final expected = _music.currentPositionMs(_clock());
      if (force || (expected - actual).abs() > 1200) {
        _observedPosition = null;
        _observedAt = null;
        _ignoreNativeUntil = _clock() + 1000;
        await player.seek(expected);
      }
      if (_disposed || !visible) return;
      if (_music.playing && state != RoomVideoState.playing) {
        _ignoreNativeUntil = _clock() + 1000;
        await player.play();
      } else if (!_music.playing && state != RoomVideoState.paused) {
        _ignoreNativeUntil = _clock() + 1000;
        await player.pause();
      }
    } catch (_) {
      if (!_disposed) onError?.call();
    } finally {
      _busy = false;
      if (_pending && !_disposed) {
        _pending = false;
        unawaited(sync(force: true));
      }
    }
  }

  Future<void> nativeState(RoomVideoState state, int positionMs) async {
    if (_disposed ||
        onCommand == null ||
        !visible ||
        _busy ||
        _publishing ||
        _clock() < _ignoreNativeUntil) {
      return;
    }
    if (state == RoomVideoState.paused && _music.playing) {
      await command('pause', positionMs);
    } else if (state == RoomVideoState.playing && !_music.playing) {
      await command('resume', positionMs);
    } else if (state == RoomVideoState.ended && _music.playing) {
      await command('pause', positionMs);
    }
  }

  Future<void> observePosition(int positionMs, {required bool playing}) async {
    final now = _clock();
    final previous = _observedPosition;
    final previousAt = _observedAt;
    _observedPosition = positionMs;
    _observedAt = now;
    if (!playing ||
        previous == null ||
        previousAt == null ||
        onCommand == null ||
        _disposed ||
        !visible ||
        _busy ||
        _publishing ||
        now < _ignoreNativeUntil) {
      return;
    }
    // A discontinuous jump is a native seek, not normal playback or buffering.
    final advance = positionMs - previous;
    final elapsed = now - previousAt;
    if (advance < -1500 || advance - elapsed > 2500) {
      await command('seek', positionMs);
    }
  }

  Future<void> command(String action, int positionMs) async {
    if (_disposed || _publishing || onCommand == null) return;
    _publishing = true;
    try {
      final updated = await onCommand!(
        action,
        positionMs.clamp(0, 86400000),
        _music.revision,
      );
      if (!_disposed &&
          updated != null &&
          updated.revision >= _music.revision &&
          updated.identity == _music.identity) {
        _music = updated;
      }
    } catch (_) {
      if (!_disposed) onError?.call();
    } finally {
      _publishing = false;
      _ignoreNativeUntil = _clock() + 700;
    }
    if (!_disposed) await sync(force: true);
  }

  void dispose() {
    _disposed = true;
  }
}
