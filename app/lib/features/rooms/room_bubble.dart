import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/blurred_network_image.dart';
import '../auth/auth_controller.dart';
import 'room_screen.dart';
import 'room_music_audio.dart';
import 'room_music_player.dart';

final roomBubbleRouteObserver = _RoomBubbleRouteObserver();

class _RoomBubbleRouteObserver extends NavigatorObserver with ChangeNotifier {
  final List<Route<dynamic>> _routes = [];
  bool _notificationScheduled = false;

  bool get isGameVisible =>
      _routes.any((route) => route.settings.name?.startsWith('/games') == true);

  void _changed() {
    if (_notificationScheduled) return;
    _notificationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notificationScheduled = false;
      notifyListeners();
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute == null) _routes.clear();
    _routes.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0) _routes.removeAt(index);
    if (newRoute != null) {
      _routes.insert(index < 0 ? _routes.length : index, newRoute);
    }
    _changed();
  }
}

/// One minimized live room per signed-in app session.
class RoomBubbleController extends ChangeNotifier {
  Room? _room;

  Room? get room => _room;

  void minimize(Room room) {
    _room = room;
    notifyListeners();
  }

  void clear({String? roomId}) {
    if (_room == null || (roomId != null && _room!.id != roomId)) return;
    _room = null;
    notifyListeners();
  }

  void update(Room room) {
    if (_room?.id != room.id) return;
    _room = room;
    notifyListeners();
  }
}

class RoomBubbleScope extends InheritedNotifier<RoomBubbleController> {
  const RoomBubbleScope({
    super.key,
    required RoomBubbleController controller,
    required super.child,
  }) : super(notifier: controller);

  static RoomBubbleController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RoomBubbleScope>()?.notifier;
}

/// Lives above the Navigator so the bubble survives pushed screens and tabs.
class RoomBubbleHost extends StatefulWidget {
  const RoomBubbleHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<RoomBubbleHost> createState() => _RoomBubbleHostState();
}

class _RoomBubbleHostState extends State<RoomBubbleHost>
    with WidgetsBindingObserver {
  static const _diameter = 66.0;
  static const _edge = 12.0;

  final _controller = RoomBubbleController();
  final _musicAudio = RoomMusicAudioController();
  Timer? _heartbeat;
  bool _refreshing = false;
  bool _draggingBubble = false;
  bool _overCloseTarget = false;
  bool _leavingBubble = false;
  Offset? _dragStartPosition;
  Offset? _dragPointerOrigin;
  Offset? _position;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _heartbeat = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(_refreshRoom()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshRoom());
  }

  Future<void> _refreshRoom() async {
    final room = _controller.room;
    final auth = AuthScope.maybeOf(context);
    if (_refreshing || _leavingBubble || room == null || auth?.token == null) {
      return;
    }
    _refreshing = true;
    try {
      final fresh = await RoomRepository(
        auth!.api,
        currentUserId: auth.publicId,
      ).show(room.id);
      if (!mounted || _controller.room?.id != room.id) return;
      if (fresh.isClosed || !fresh.members.any((member) => member.isMe)) {
        _controller.clear(roomId: room.id);
        unawaited(_musicAudio.stop());
      } else {
        _controller.update(fresh);
        if (fresh.music == null) unawaited(_musicAudio.stop());
      }
    } on ApiException catch (error) {
      if (mounted && error.statusCode == 404) {
        _controller.clear(roomId: room.id);
        unawaited(_musicAudio.stop());
      }
    } catch (_) {
      // Keep the bubble on a temporary network failure.
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _openRoom(Room room) async {
    if (_leavingBubble || _controller.room?.id != room.id) return;
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    _controller.clear(roomId: room.id);
    await navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RoomScreen(room: room, resumeMinimized: true),
      ),
    );
  }

  Offset _clamp(Offset value, Size size, EdgeInsets padding, double keyboard) {
    final maxX = (size.width - _diameter - _edge).clamp(_edge, double.infinity);
    final maxY = (size.height - _diameter - padding.bottom - keyboard - _edge)
        .clamp(padding.top + _edge, double.infinity);
    return Offset(
      value.dx.clamp(_edge, maxX),
      value.dy.clamp(padding.top + _edge, maxY),
    );
  }

  Rect _closeTarget(Size size, EdgeInsets padding, double keyboard) =>
      Rect.fromCenter(
        center: Offset(
          size.width / 2,
          size.height - padding.bottom - keyboard - 72,
        ),
        width: 132,
        height: 104,
      );

  Offset _snapToEdge(
    Offset position,
    Size size,
    EdgeInsets padding,
    double keyboard,
  ) => _clamp(
    Offset(
      position.dx + _diameter / 2 < size.width / 2
          ? _edge
          : size.width - _diameter - _edge,
      position.dy,
    ),
    size,
    padding,
    keyboard,
  );

  Future<void> _leaveBubble(Room room) async {
    final auth = AuthScope.maybeOf(context);
    if (_leavingBubble ||
        _controller.room?.id != room.id ||
        auth?.token == null) {
      return;
    }
    setState(() => _leavingBubble = true);
    try {
      await RoomRepository(
        auth!.api,
        currentUserId: auth.publicId,
      ).leave(room.id);
      if (!mounted) return;
      await _musicAudio.stop();
      _controller.clear(roomId: room.id);
      setState(() {
        _draggingBubble = false;
        _overCloseTarget = false;
        _leavingBubble = false;
        _dragStartPosition = null;
        _dragPointerOrigin = null;
        _position = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _draggingBubble = false;
        _overCloseTarget = false;
        _leavingBubble = false;
        _dragStartPosition = null;
        _dragPointerOrigin = null;
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).roomLeaveFailed)),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _heartbeat?.cancel();
    _musicAudio.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    if (auth?.isSignedIn != true && _controller.room != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.clear();
          unawaited(_musicAudio.stop());
        }
      });
    }
    return RoomBubbleScope(
      controller: _controller,
      child: RoomMusicAudioScope(
        controller: _musicAudio,
        child: ListenableBuilder(
          listenable: Listenable.merge([_controller, roomBubbleRouteObserver]),
          builder: (context, _) {
            final room = auth?.isSignedIn == true ? _controller.room : null;
            final media = MediaQuery.of(context);
            final size = media.size;
            final padding = media.padding;
            final keyboard = media.viewInsets.bottom;
            final position = _clamp(
              _position ??
                  Offset(size.width - _diameter - _edge, size.height - 170),
              size,
              padding,
              keyboard,
            );
            final closeTarget = _closeTarget(size, padding, keyboard);
            final l = AppLocalizations.of(context);
            return Stack(
              children: [
                widget.child,
                if (room?.music?.source == 'library')
                  RoomMusicPlayer(
                    key: ValueKey('minimized-music-${room!.music!.identity}'),
                    music: room.music!,
                    visible: false,
                    audioEnabled: !roomBubbleRouteObserver.isGameVisible,
                  ),
                if (room != null &&
                    _draggingBubble &&
                    !roomBubbleRouteObserver.isGameVisible)
                  Positioned.fromRect(
                    key: const ValueKey('room-bubble-target-positioned'),
                    rect: closeTarget,
                    child: IgnorePointer(
                      child: Material(
                        key: const ValueKey('room-bubble-close-target'),
                        color: _overCloseTarget
                            ? AppColors.danger
                            : AppPalette.of(context).surfaceHigh,
                        elevation: 12,
                        borderRadius: BorderRadius.circular(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _leavingBubble
                                ? const SizedBox.square(
                                    dimension: 26,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                    ),
                                  )
                                : Icon(
                                    Icons.close_rounded,
                                    key: _overCloseTarget
                                        ? const ValueKey(
                                            'room-bubble-close-active',
                                          )
                                        : null,
                                    color: AppPalette.of(context).textPrimary,
                                    size: 30,
                                  ),
                            const SizedBox(height: 4),
                            Text(
                              l.roomDropToLeave,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(
                                color: AppPalette.of(context).textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (room != null && !roomBubbleRouteObserver.isGameVisible)
                  Positioned(
                    key: const ValueKey('room-bubble-positioned'),
                    left: position.dx,
                    top: position.dy,
                    child: Semantics(
                      button: true,
                      label: l.roomReturnToRoom(room.name),
                      customSemanticsActions: {
                        CustomSemanticsAction(label: l.roomLeaveRoom): () =>
                            unawaited(_leaveBubble(room)),
                      },
                      child: Listener(
                        onPointerMove: (event) {
                          if (!_draggingBubble ||
                              _leavingBubble ||
                              _dragPointerOrigin == null) {
                            return;
                          }
                          setState(() {
                            _position = _clamp(
                              (_dragStartPosition ?? position) +
                                  (event.position - _dragPointerOrigin!),
                              size,
                              padding,
                              keyboard,
                            );
                            _overCloseTarget = closeTarget.contains(
                              _position! +
                                  const Offset(_diameter / 2, _diameter / 2),
                            );
                          });
                        },
                        child: GestureDetector(
                          key: const ValueKey('room-bubble'),
                          onTap: () => unawaited(_openRoom(room)),
                          onPanUpdate: _leavingBubble
                              ? null
                              : (details) => setState(() {
                                  _position = _clamp(
                                    position + details.delta,
                                    size,
                                    padding,
                                    keyboard,
                                  );
                                }),
                          onPanEnd: _leavingBubble
                              ? null
                              : (_) => setState(() {
                                  _position = _snapToEdge(
                                    _position ?? position,
                                    size,
                                    padding,
                                    keyboard,
                                  );
                                }),
                          onLongPressStart: _leavingBubble
                              ? null
                              : (details) => setState(() {
                                  _dragStartPosition = position;
                                  _dragPointerOrigin = details.globalPosition;
                                  _draggingBubble = true;
                                  _overCloseTarget = false;
                                }),
                          onLongPressEnd: _leavingBubble
                              ? null
                              : (_) {
                                  if (_overCloseTarget) {
                                    unawaited(_leaveBubble(room));
                                  } else {
                                    setState(() {
                                      _draggingBubble = false;
                                      _dragStartPosition = null;
                                      _dragPointerOrigin = null;
                                      _position = _snapToEdge(
                                        _position ?? position,
                                        size,
                                        padding,
                                        keyboard,
                                      );
                                    });
                                  }
                                },
                          onLongPressCancel: _leavingBubble
                              ? null
                              : () => setState(() {
                                  _draggingBubble = false;
                                  _dragStartPosition = null;
                                  _dragPointerOrigin = null;
                                  _overCloseTarget = false;
                                }),
                          child: Material(
                            elevation: 9,
                            color: AppPalette.of(context).surfaceHigh,
                            shadowColor: AppPalette.of(context).bg,
                            shape: const CircleBorder(
                              side: BorderSide(
                                color: AppColors.accent,
                                width: 2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: SizedBox.square(
                              dimension: _diameter,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  room.imageUrl == null
                                      ? Icon(
                                          Icons.meeting_room_rounded,
                                          color: AppPalette.of(context)
                                              .textPrimary,
                                          size: 32,
                                        )
                                      : BlurredNetworkImage(
                                          url: room.imageUrl!,
                                          fit: BoxFit.cover,
                                          error: Icon(
                                            Icons.meeting_room_rounded,
                                            color: AppPalette.of(context)
                                                .textPrimary,
                                            size: 32,
                                          ),
                                        ),
                                  if (room.music?.playing == true)
                                    const Positioned.fill(
                                      child: Center(
                                        child: _PlayingMusicBadge(),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlayingMusicBadge extends StatefulWidget {
  const _PlayingMusicBadge();

  @override
  State<_PlayingMusicBadge> createState() => _PlayingMusicBadgeState();
}

class _PlayingMusicBadgeState extends State<_PlayingMusicBadge>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('room-bubble-music-playing'),
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      color: AppColors.accent,
      shape: BoxShape.circle,
      border: Border.all(color: AppPalette.of(context).textPrimary, width: 1.5),
    ),
    child: AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) =>
          Transform.scale(scale: .8 + .25 * _pulse.value, child: child),
      child: Icon(
        Icons.graphic_eq_rounded,
        size: 16,
        color: AppPalette.of(context).textPrimary,
      ),
    ),
  );
}
