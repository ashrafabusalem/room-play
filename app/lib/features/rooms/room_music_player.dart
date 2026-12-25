import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart' hide PlayerState;
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_music_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'room_music_audio.dart';
import 'room_youtube_sync.dart';

final roomMusicRouteObserver = RouteObserver<ModalRoute<dynamic>>();

RoomVideoState _mapVideoState(PlayerState state) => switch (state) {
  PlayerState.playing => RoomVideoState.playing,
  PlayerState.paused => RoomVideoState.paused,
  PlayerState.buffering => RoomVideoState.buffering,
  PlayerState.ended => RoomVideoState.ended,
  _ => RoomVideoState.unknown,
};

class _IframeRoomPlayback extends RoomYoutubePlayback {
  _IframeRoomPlayback(this.controller);
  final YoutubePlayerController controller;
  @override
  Future<int> get positionMs async =>
      ((await controller.currentTime.timeout(const Duration(seconds: 5))) *
              1000)
          .round();
  @override
  Future<RoomVideoState> get state async =>
      _mapVideoState(controller.value.playerState);
  @override
  Future<void> seek(int positionMs) =>
      controller.seekTo(seconds: positionMs / 1000, allowSeekAhead: true);
  @override
  Future<void> play() => controller.playVideo();
  @override
  Future<void> pause() => controller.pauseVideo();
}

/// Library tracks play through the shared audio controller. YouTube uses its
/// visible player and pauses when that player is hidden.
class RoomMusicPlayer extends StatefulWidget {
  const RoomMusicPlayer({
    super.key,
    required this.music,
    required this.visible,
    this.audioEnabled = true,
    this.audioPlayerFactory,
    this.onDismiss,
    this.onDrag,
    this.inlineYoutube = false,
    this.refreshYoutube,
    this.onYoutubeCommand,
  });

  final RoomMusic music;
  final bool visible;
  final bool audioEnabled;
  final AudioPlayer Function()? audioPlayerFactory;
  final VoidCallback? onDismiss;
  final GestureDragUpdateCallback? onDrag;
  final bool inlineYoutube;
  final Future<RoomMusicSnapshot> Function()? refreshYoutube;
  final Future<RoomMusic?> Function(
    String action,
    int positionMs,
    int revision,
  )?
  onYoutubeCommand;

  @override
  State<RoomMusicPlayer> createState() => _RoomMusicPlayerState();
}

class _RoomMusicPlayerState extends State<RoomMusicPlayer>
    with WidgetsBindingObserver, RouteAware {
  RoomMusicAudioController? _sharedAudio;
  RoomMusicAudioController? _localAudio;
  YoutubePlayerController? _youtube;
  Timer? _youtubeSyncTimer;
  RoomYoutubeSynchronizer? _youtubeSync;
  StreamSubscription<YoutubePlayerValue>? _youtubeValues;
  StreamSubscription<YoutubeVideoState>? _youtubePositions;
  bool _youtubeRefreshing = false, _remoteStopped = false;
  bool _youtubeReady = false;
  int _stopRevision = -1;
  double _durationSeconds = 0;
  double? _seekingSeconds;
  ModalRoute<dynamic>? _route;
  bool _routeVisible = true;
  bool _appVisible = true;

  bool get _mayShowYoutube =>
      widget.visible && _routeVisible && _appVisible && !_remoteStopped;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.music.source == 'youtube' && widget.music.youtubeId != null) {
      _youtube = YoutubePlayerController(
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
          mute: false,
          privacyEnhancedMode: true,
        ),
      );
      _youtubeSync = RoomYoutubeSynchronizer(
        music: widget.music,
        player: _IframeRoomPlayback(_youtube!),
        onCommand: widget.onYoutubeCommand == null
            ? null
            : (action, position, revision) =>
                  widget.onYoutubeCommand!(action, position, revision),
      );
      _youtubeValues = _youtube!.listen((value) {
        if (!mounted ||
            !_youtubeReady ||
            value.playerState == PlayerState.unknown ||
            value.playerState == PlayerState.buffering) {
          return;
        }
        unawaited(_forwardYoutubeState(value.playerState));
      });
      _youtubePositions = _youtube!.videoStateStream.listen((value) {
        if (!mounted || !_youtubeReady) return;
        unawaited(
          _youtubeSync!.observePosition(
            value.position.inMilliseconds,
            playing: _youtube!.value.playerState == PlayerState.playing,
          ),
        );
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_initializeYoutube());
      });
      _youtubeSyncTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => unawaited(_correctYoutubeDrift()),
      );
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_syncAudio());
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sharedAudio = RoomMusicAudioScope.maybeOf(context);
    if (!identical(sharedAudio, _sharedAudio)) {
      _sharedAudio?.release();
      _sharedAudio = sharedAudio;
      _sharedAudio?.retain();
    }
    final route = ModalRoute.of(context);
    if (route != null && route != _route) {
      roomMusicRouteObserver.unsubscribe(this);
      _route = route;
      _routeVisible = route.isCurrent;
      roomMusicRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didUpdateWidget(RoomMusicPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.music.identity != widget.music.identity ||
        oldWidget.music.revision != widget.music.revision ||
        oldWidget.music.changedAtMs != widget.music.changedAtMs ||
        oldWidget.music.playing != widget.music.playing ||
        oldWidget.music.positionMs != widget.music.positionMs ||
        oldWidget.audioEnabled != widget.audioEnabled ||
        oldWidget.visible != widget.visible;
    if (!changed) return;
    if (widget.music.source == 'youtube') {
      if (widget.music.revision > _stopRevision) _remoteStopped = false;
      _youtubeSync?.update(widget.music);
      unawaited(_syncYoutube());
    } else {
      unawaited(_syncAudio());
    }
  }

  @override
  void didPushNext() {
    if (mounted) setState(() => _routeVisible = false);
    unawaited(_syncYoutube());
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => _routeVisible = true);
    unawaited(_syncYoutube());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) {
      setState(() => _appVisible = state == AppLifecycleState.resumed);
    }
    unawaited(_syncYoutube());
  }

  Future<void> _syncAudio() async {
    if (widget.music.source != 'library') return;
    final controller =
        _sharedAudio ??
        (_localAudio ??= RoomMusicAudioController(
          playerFactory: widget.audioPlayerFactory,
        ));
    await controller.sync(widget.music, enabled: widget.audioEnabled);
  }

  Future<void> _initializeYoutube() async {
    try {
      await _youtube!.cueVideoById(
        videoId: widget.music.youtubeId!,
        startSeconds: widget.music.currentPositionMs() / 1000,
      );
      if (!mounted) return;
      await _syncYoutube();
      _youtubeReady = true;
      final duration = await _youtube!.duration;
      if (mounted) setState(() => _durationSeconds = duration);
    } catch (_) {
      /* A visible Play button remains available for autoplay restrictions. */
    }
  }

  Future<void> _forwardYoutubeState(PlayerState state) async {
    try {
      final position = await _youtube!.currentTime;
      if (!mounted) return;
      await _youtubeSync?.nativeState(
        _mapVideoState(state),
        (position * 1000).round(),
      );
      if (_durationSeconds <= 0) {
        final duration = await _youtube!.duration;
        if (mounted && duration > 0) {
          setState(() => _durationSeconds = duration);
        }
      }
    } catch (_) {}
  }

  Future<void> _syncYoutube() async {
    final sync = _youtubeSync;
    if (sync == null || !mounted) return;
    sync.visible = _mayShowYoutube;
    await sync.sync(force: true);
  }

  Future<void> _correctYoutubeDrift() async {
    final sync = _youtubeSync;
    if (sync == null || !mounted) return;
    sync.visible = _mayShowYoutube;
    unawaited(sync.sync());
    if (_youtubeRefreshing) return;
    _youtubeRefreshing = true;
    try {
      if (widget.refreshYoutube != null && _mayShowYoutube) {
        final snapshot = await widget.refreshYoutube!();
        if (!mounted) return;
        if (snapshot.revision >= sync.music.revision) {
          if (snapshot.music == null ||
              snapshot.music!.identity != widget.music.identity) {
            setState(() {
              _remoteStopped = true;
              _stopRevision = snapshot.revision;
            });
          } else {
            sync.update(snapshot.music!);
          }
        }
      }
      sync.visible = _mayShowYoutube;
      await sync.sync();
      if (mounted && widget.inlineYoutube) setState(() {});
    } catch (_) {
      /* The last confirmed timeline remains usable during a failed refresh. */
    } finally {
      _youtubeRefreshing = false;
    }
  }

  @override
  void dispose() {
    _youtubeSyncTimer?.cancel();
    _youtubeSync?.dispose();
    unawaited(_youtubeValues?.cancel());
    unawaited(_youtubePositions?.cancel());
    roomMusicRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _sharedAudio?.release();
    _localAudio?.dispose();
    if (_youtube != null) unawaited(_youtube!.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _youtube;
    if (controller == null) return const SizedBox.shrink();
    final video = LayoutBuilder(
      builder: (context, constraints) {
        final width = widget.inlineYoutube
            ? constraints.maxWidth
            : RoomYoutubeDock.playerWidth;
        final height = math.max(200.0, width * 9 / 16);
        return SizedBox(
          width: width,
          height: widget.inlineYoutube ? height : RoomYoutubeDock.playerHeight,
          child: YoutubePlayer(
            controller: controller,
            aspectRatio:
                width /
                (widget.inlineYoutube ? height : RoomYoutubeDock.playerHeight),
          ),
        );
      },
    );
    return Offstage(
      offstage: !_mayShowYoutube,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.inlineYoutube)
            video
          else
            RoomYoutubeDock(
              key: const ValueKey('room-music-youtube-player'),
              onDismiss: widget.onDismiss,
              onDrag: widget.onDrag,
              child: video,
            ),
          SizedBox(
            width: widget.inlineYoutube ? null : RoomYoutubeDock.playerWidth,
            child: _youtubeTransport(context),
          ),
        ],
      ),
    );
  }

  Widget _youtubeTransport(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sync = _youtubeSync!;
    final music = sync.music;
    return Material(
      color: AppPalette.of(context).surfaceHigh,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (widget.inlineYoutube)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 10),
                    child: Text(
                      l.roomYoutubePlayback,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              if (widget.onYoutubeCommand != null)
                IconButton(
                  key: const ValueKey('youtube-room-toggle'),
                  tooltip: music.playing ? l.roomMusicPause : l.roomMusicResume,
                  onPressed: () async {
                    final actual = await _youtube!.currentTime;
                    if (mounted) {
                      await sync.command(
                        music.playing ? 'pause' : 'resume',
                        (actual * 1000).round(),
                      );
                    }
                  },
                  icon: Icon(
                    music.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: AppColors.accent,
                  ),
                ),
              if (!widget.inlineYoutube) const Spacer(),
              IconButton(
                key: const ValueKey('youtube-room-resync'),
                tooltip: l.roomYoutubeSync,
                onPressed: () async {
                  await _correctYoutubeDrift();
                  await _syncYoutube();
                },
                icon: const Icon(Icons.sync_rounded, color: AppColors.accent),
              ),
            ],
          ),
          if (widget.inlineYoutube &&
              widget.onYoutubeCommand != null &&
              _durationSeconds > 0)
            Slider(
              key: const ValueKey('youtube-room-seek'),
              min: 0,
              max: _durationSeconds,
              value: (_seekingSeconds ?? music.currentPositionMs() / 1000)
                  .clamp(0, _durationSeconds),
              onChanged: (value) => setState(() => _seekingSeconds = value),
              onChangeEnd: (value) async {
                await sync.command('seek', (value * 1000).round());
                if (mounted) setState(() => _seekingSeconds = null);
              },
            ),
          if (widget.inlineYoutube)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 10, 8),
              child: Text(
                widget.onYoutubeCommand == null
                    ? l.roomYoutubePlayHint
                    : l.roomYoutubeSharedHint,
                style: TextStyle(
                  color: AppPalette.of(context).textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Decorative equalizer that animates while a track is playing.
class RoomMusicEqualizer extends StatefulWidget {
  const RoomMusicEqualizer({
    super.key,
    required this.playing,
    this.keyPrefix = 'room-music-equalizer',
  });

  final bool playing;
  final String keyPrefix;

  @override
  State<RoomMusicEqualizer> createState() => _RoomMusicEqualizerState();
}

class _RoomMusicEqualizerState extends State<RoomMusicEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _pulse.repeat();
  }

  @override
  void didUpdateWidget(RoomMusicEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing == widget.playing) return;
    if (widget.playing) {
      _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      key: ValueKey(widget.keyPrefix),
      width: 24,
      height: 24,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var index = 0; index < 5; index++)
              SizedBox(
                key: ValueKey('${widget.keyPrefix}-bar-$index'),
                width: 3,
                height: widget.playing
                    ? 5 +
                          15 *
                              math
                                  .sin(_pulse.value * math.pi * 2 + index * .8)
                                  .abs()
                    : 6 + (index.isEven ? 4 : 0),
                child: const ColoredBox(color: AppColors.accent),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Movable, visible video card. The embedded player keeps its native controls;
/// dismissing it disposes the player instead of hiding live audio.
class RoomYoutubeDock extends StatelessWidget {
  const RoomYoutubeDock({
    super.key,
    required this.child,
    this.onDismiss,
    this.onDrag,
  });

  static const double playerWidth = 200;
  static const double playerHeight = 200;
  static const double dockHeight = 232;
  static const double totalHeight = dockHeight + 48;

  final Widget child;
  final VoidCallback? onDismiss;
  final GestureDragUpdateCallback? onDrag;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: AppPalette.of(context).surfaceHigh,
      elevation: 10,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: playerWidth,
        height: dockHeight,
        child: Column(
          children: [
            SizedBox(
              height: dockHeight - playerHeight,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('room-music-youtube-drag'),
                      behavior: HitTestBehavior.opaque,
                      onPanUpdate: onDrag,
                      child: Row(
                        children: [
                          const SizedBox(width: 4),
                          Icon(
                            Icons.drag_indicator_rounded,
                            size: 16,
                            color: AppPalette.of(context).textSecondary,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              l.roomMusicMovePlayer,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('room-music-youtube-close'),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    tooltip: l.roomMusicClosePlayer,
                    onPressed: onDismiss,
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 32,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            SizedBox(width: playerWidth, height: playerHeight, child: child),
          ],
        ),
      ),
    );
  }
}
