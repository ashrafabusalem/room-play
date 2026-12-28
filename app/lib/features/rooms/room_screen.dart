import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/appearance_controller.dart';
import '../../core/theme/appearance_settings_screen.dart';
import '../../core/api/api_exception.dart';
import '../../data/mock_data.dart';
import '../../data/chat_message_merge.dart';
import '../../data/models.dart';
import '../../data/room_realtime.dart';
import '../../data/room_repository.dart';
import '../../data/room_music_repository.dart';
import '../../data/social_repository.dart';
import '../../data/gift_repository.dart';
import '../../data/wallet_repository.dart';
import '../../data/game_request_repository.dart';
import '../../data/room_active_games_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/blurred_network_image.dart';
import '../../widgets/image_crop_screen.dart';
import '../auth/auth_controller.dart';
import '../messages/messages_screen.dart';
import '../games/truth_or_dare_screen.dart';
import '../games/spy_game_screen.dart';
import '../games/room_pool_screen.dart';
import '../games/ludo_screen.dart';
import '../games/color_clash_screen.dart';
import 'room_share_link.dart';
import 'room_like_button.dart';
import 'room_bubble.dart';
import 'room_music_player.dart';
import 'room_music_audio.dart';
import 'room_music_sheet.dart';
import 'room_background_picker.dart';
import 'room_spectacle.dart';
import 'room_effect_painter.dart';
import 'room_animal_effect.dart';
import 'room_invite_sheet.dart';
import 'room_active_games.dart';
import 'room_pin_dialog.dart';
import 'room_membership_invitation_dialog.dart';
import 'room_profile_panel.dart';
import 'room_seat_layout.dart';
import 'room_settings_sheet.dart';
import 'room_theme.dart';
import 'room_wedding_stage.dart';
import 'room_courtroom_stage.dart';
import 'room_courtroom_roles_sheet.dart';
import 'room_bottom_bar.dart';
import 'room_chat_filters.dart';
import 'room_effect_settings.dart';
import 'room_gift_banner.dart';
import 'room_gift_sound.dart';
import 'room_video_gift.dart';
import 'room_level.dart';
import 'room_member_card.dart';
import 'room_reward_burst.dart';
import 'room_arrivals.dart';
import 'room_effects_grid.dart';
import 'room_seat_reaction.dart';
import 'seat_microphone_badge.dart';
import 'room_challenge_bar.dart';
import '../../widgets/game_motion.dart';

/// The voice room: configurable seats, live chat, and the control bar.
///
/// Everything here is local state over mock data. The pieces that will need a
/// backend are marked with `// SERVER:` so they are easy to find later.
class RoomScreen extends StatelessWidget {
  const RoomScreen({
    super.key,
    required this.room,
    this.resumeMinimized = false,
  });

  final Room room;
  final bool resumeMinimized;

  // Room backgrounds are dark artwork, so the room and everything it opens on
  // top of itself stay dark even when the rest of the app is light. The theme
  // sits above the state so its sheets and dialogs inherit it too.
  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.dark,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: _RoomView(room: room, resumeMinimized: resumeMinimized),
    ),
  );
}

typedef _Celebration = ({LiveGift? gift, ChatMessage? effect, int chain});

class _RoomView extends StatefulWidget {
  const _RoomView({required this.room, required this.resumeMinimized});

  final Room room;
  final bool resumeMinimized;

  @override
  State<_RoomView> createState() => _RoomViewState();
}

class _RoomViewState extends State<_RoomView>
    with RouteAware, WidgetsBindingObserver {
  static const _repo = MockRepository();

  final _challengeKey = GlobalKey<RoomChallengeBarState>();
  final _chatController = TextEditingController();
  final _chatFocusNode = FocusNode();
  ModalRoute<dynamic>? _roomRoute;
  final _scrollController = ScrollController();

  late List<ChatMessage> _messages = RegExp(r'^\d{6}$').hasMatch(widget.room.id)
      ? const []
      : _repo.roomChat();
  bool _micOn = false;
  bool _liked = false;
  bool _savingFavorite = false;
  late final _roomState = ValueNotifier<Room>(
    widget.room.copyWith(
      seats: [
        for (final seat in widget.room.seats)
          seat.user?.isMe == true ? seat.copyWith(clearUser: true) : seat,
      ],
    ),
  );
  Room get _room => _roomState.value;
  set _room(Room room) {
    final previous = _roomState.value;
    if (room.id == previous.id &&
        room.musicRevision >= 0 &&
        room.musicRevision < previous.musicRevision) {
      room = room.copyWith(
        music: previous.music,
        clearMusic: previous.music == null,
        musicRevision: previous.musicRevision,
      );
    }
    _roomState.value = room;
    final me = room.seats
        .map((seat) => seat.user)
        .whereType<AppUser>()
        .where((user) => user.isMe)
        .firstOrNull;
    _micOn = me != null && !me.micMuted && !me.micLocked;
  }

  bool _seatLeaveDialogOpen = false;
  bool _micRequestInFlight = false;
  bool _speakerDialogOpen = false;
  String? _lastSpeakerOffer;
  RoomRepository? _rooms;
  RoomRealtime? _realtime;
  bool _connected = false;
  bool _animalsWarmed = false;
  bool _entered = false;
  final Completer<bool> _joined = Completer<bool>();
  bool _seatRequestInFlight = false;
  LiveGift? _liveGift;
  final _combos = GiftCombos();
  int _chain = 1;
  ChatMessage? _liveEffect;
  Timer? _giftTimer;
  final _celebrations = <_Celebration>[];
  RoomRewardStatus? _reward;
  Timer? _rewardTimer;
  int _rewardBurstAmount = 0;
  int _rewardBurstSequence = 0;
  Timer? _gameRequestTimer;
  Timer? _activeGamesTimer;
  List<RoomActiveGame> _activeGames = const [];
  bool _activeGamesRefreshing = false;
  String? _joiningGame;
  Timer? _messageRefreshTimer;
  Timer? _stateRefreshTimer;
  bool _messageRefreshing = false;
  bool _gameRequestDialogOpen = false;
  bool _welcomeShown = false;
  bool _showMyEntrance = false;
  bool _leaving = false;
  bool _leaveDialogOpen = false;
  bool _musicSheetOpen = false;
  bool _pickingRoomAudio = false;
  String? _dismissedYoutubeId;
  Offset _youtubeOffset = const Offset(12, 96);
  bool _allowPop = false;
  bool _chatExpanded = false;
  final _stageScrollController = ScrollController();
  final _stageContentKey = GlobalKey();
  final _controlBarKey = GlobalKey();
  double? _stageContentHeight;
  double? _controlBarHeight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    roomBubbleRouteObserver.addListener(_onRoomRouteChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_entered &&
          !_pickingRoomAudio &&
          _rooms != null &&
          _room.seats.any((seat) => seat.user?.isMe == true)) {
        unawaited(_releaseSeatOnBackground());
      }
    }
  }

  Future<void> _releaseSeatOnBackground() async {
    try {
      final room = await _rooms!.leaveSeat(_room.id);
      if (mounted) setState(() => _room = room);
    } catch (_) {
      // A stale-seat timeout on the server remains the fallback if offline.
    }
  }

  void _onRoomRouteChanged() {
    if (mounted) setState(() {});
  }

  void _dismissChatFocus() {
    _chatFocusNode.unfocus(disposition: UnfocusDisposition.scope);
  }

  void _pinStageToChat() {
    if (_stageScrollController.hasClients &&
        _stageScrollController.offset != 0) {
      _stageScrollController.jumpTo(0);
    }
  }

  @override
  void didPushNext() => _dismissChatFocus();

  @override
  void didPopNext() => _dismissChatFocus();

  /// [seatExtra] is the spare room handed to the seats in this layout. It is
  /// taken off again so the stored height is what the stage really needs.
  void _measureRoomLayout(double seatExtra) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stage = _stageContentKey.currentContext?.findRenderObject();
      final controls = _controlBarKey.currentContext?.findRenderObject();
      if (stage is! RenderBox || controls is! RenderBox) return;
      final stageHeight = stage.size.height - seatExtra;
      final controlsHeight = controls.size.height;
      if ((_stageContentHeight == null ||
              (stageHeight - _stageContentHeight!).abs() > .5) ||
          (_controlBarHeight == null ||
              (controlsHeight - _controlBarHeight!).abs() > .5)) {
        setState(() {
          _stageContentHeight = stageHeight;
          _controlBarHeight = controlsHeight;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_animalsWarmed) {
      _animalsWarmed = true;
      unawaited(precacheImage(AnimalEffect.artwork, context));
    }
    final route = ModalRoute.of(context);
    if (route != null && route != _roomRoute) {
      roomMusicRouteObserver.unsubscribe(this);
      _roomRoute = route;
      roomMusicRouteObserver.subscribe(this, route);
    }
    if (_connected) return;
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null || !RegExp(r'^\d{6}$').hasMatch(widget.room.id)) {
      return;
    }
    _connected = true;
    _rooms = RoomRepository(auth!.api, currentUserId: auth.publicId);
    unawaited(_loadFavorite());
    _realtime = RoomRealtime(token: auth.token!, currentUserId: auth.publicId);
    unawaited(_join());
  }

  Future<bool> _join() async {
    try {
      final bubble = RoomBubbleScope.maybeOf(context);
      final audio = RoomMusicAudioScope.maybeOf(context);
      final minimized = bubble?.room;
      final resume = widget.resumeMinimized || minimized?.id == _room.id;
      final room = await _joinWithPin(resume: resume);
      if (room == null) {
        if (!_joined.isCompleted) _joined.complete(false);
        if (mounted) _exitRoom(keepMusic: true);
        return false;
      }
      if (minimized != null && minimized.id != _room.id) {
        await _rooms!.leave(minimized.id);
        bubble!.clear(roomId: minimized.id);
        if (audio != null) unawaited(audio.stop());
      }
      if (resume) bubble?.clear(roomId: _room.id);
      if (mounted) {
        setState(() {
          _room = room;
          _entered = true;
        });
      }
      if (!_joined.isCompleted) _joined.complete(true);
      await _loadReward();
      final messages = await _rooms!.messages(_room.id);
      if (mounted) {
        setState(() => _messages = mergeChatMessages(messages, _messages));
      }
      if (!_welcomeShown && mounted) {
        unawaited(
          _showWelcomeOnce().then((_) {
            if (mounted && !resume && !_leaving) {
              setState(() => _showMyEntrance = true);
            }
          }),
        );
      }
      _messageRefreshTimer ??= Timer.periodic(
        const Duration(seconds: 2),
        (_) => unawaited(_refreshMessages()),
      );
      _stateRefreshTimer ??= Timer.periodic(
        const Duration(seconds: 2),
        (_) => unawaited(_refreshRoomState()),
      );
      unawaited(_refreshActiveGames());
      _activeGamesTimer ??= Timer.periodic(
        const Duration(seconds: 3),
        (_) => unawaited(_refreshActiveGames()),
      );
      await _realtime!.listen(
        _room.id,
        (room) {
          if (!mounted || _leaving) return;
          if (_seatRequestInFlight || room.stateVersion <= _room.stateVersion) {
            return;
          }
          if (_entered && !room.members.any((member) => member.isMe)) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context).roomYouWereRemoved),
              ),
            );
            _exitRoom();
          } else if (room.isClosed) {
            _exitRoom();
          } else {
            if (_room.music != null && room.music == null) {
              final audio = RoomMusicAudioScope.maybeOf(context);
              if (audio != null) unawaited(audio.stop());
            }
            setState(() => _room = room.copyWith(viewerState: _room));
            unawaited(_refreshRoomState());
          }
        },
        onMusic: (snapshot) {
          if (!mounted || _leaving || snapshot.revision < _room.musicRevision) {
            return;
          }
          setState(
            () => _room = _room.copyWith(
              music: snapshot.music,
              clearMusic: snapshot.music == null,
              musicRevision: snapshot.revision,
            ),
          );
        },
        onMessage: (message) {
          // Someone reading older messages stays where they are.
          final following =
              !_scrollController.hasClients || _scrollController.offset < 80;
          if (mounted &&
              (int.tryParse(message.id) ?? 0) >
                  (_rooms?.chatAfterId[_room.id] ?? -1) &&
              (message.id.isEmpty ||
                  !_messages.any((item) => item.id == message.id))) {
            setState(() => _messages = [..._messages, message]);
            if (message.isEffect) _showEffect(message);
            if (message.isGift) _receiveGift(message);
          }
          if (following) _scrollToNewest();
        },
      );
      if (_isHost) {
        _gameRequestTimer ??= Timer.periodic(
          const Duration(seconds: 2),
          (_) => unawaited(_checkGameRequests()),
        );
        unawaited(_checkGameRequests());
      }
      return true;
    } catch (error) {
      if (!_joined.isCompleted) _joined.complete(false);
      if (mounted && !_entered) {
        final l = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException &&
                      error.kind == ApiErrorKind.tooManyRequests
                  ? l.roomPinTooMany
                  : l.errorNetwork,
            ),
          ),
        );
        _exitRoom(keepMusic: true);
      }
      return false;
    }
  }

  Future<Room?> _joinWithPin({required bool resume}) async {
    String? pin;
    final authId = AuthScope.of(context).publicId;
    final style =
        AppearanceScope.maybeOf(context)?.entrance ?? EntranceStyle.nova;
    if (_room.requiresPin &&
        authId != _room.hostId &&
        !resume &&
        !_room.members.any((member) => member.isMe)) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return null;
      pin = await _promptForPin();
      if (pin == null) return null;
    }
    while (mounted) {
      try {
        return await _rooms!.join(
          _room.id,
          asAudience: !resume,
          pin: pin,
          entranceStyle: style.name,
        );
      } on ApiException catch (error) {
        if (error.errorFor('pin') == null) rethrow;
        if (pin != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).roomPinInvalid),
            ),
          );
        }
        pin = await _promptForPin();
        if (pin == null) return null;
      }
    }
    return null;
  }

  Future<String?> _promptForPin() =>
      mounted ? showRoomPinDialog(context) : Future<String?>.value(null);

  Future<void> _loadFavorite() async {
    try {
      final rooms = await _rooms!.rooms(favorites: true);
      if (mounted && !_savingFavorite) {
        setState(() => _liked = rooms.any((room) => room.id == _room.id));
      }
    } catch (_) {
      /* Retry when reopening the room. */
    }
  }

  Future<void> _toggleFavorite() async {
    if (_savingFavorite || _rooms == null || _isHost) return;
    _savingFavorite = true;
    final wasLiked = _liked;
    if (mounted) setState(() => _liked = !wasLiked);
    try {
      await _rooms!.favorite(_room.id, !wasLiked);
    } catch (_) {
      if (mounted) {
        setState(() => _liked = wasLiked);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      _savingFavorite = false;
    }
  }

  Future<void> _showWelcomeOnce() async {
    _welcomeShown = true;
    final auth = AuthScope.of(context);
    final preferences = await SharedPreferences.getInstance();
    final key = 'room_welcome_seen_${auth.publicId ?? 'guest'}_${_room.id}';
    if (preferences.getBool(key) == true) return;
    await preferences.setBool(key, true);
    if (!mounted) return;
    await _showRoomInfo(welcome: true);
  }

  Future<void> _showRoomInfo({bool welcome = false}) async {
    if (!mounted) return;
    if (!welcome) return _showGroupInfo();
    final l = AppLocalizations.of(context);
    final image = _room.backgroundUrl ?? _room.imageUrl;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: .68),
      transitionDuration: const Duration(milliseconds: 360),
      pageBuilder: (sheetContext, _, _) => Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: Colors.transparent,
          child: SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * .72,
              ),
              decoration: BoxDecoration(
                color: AppPalette.of(context).bgElevated,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 240,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (image != null)
                          BlurredNetworkImage(
                            url: image,
                            fit: BoxFit.cover,
                            error: const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: AppColors.heroGradient,
                              ),
                            ),
                          )
                        else
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: AppColors.heroGradient,
                            ),
                          ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppPalette.of(context).bgElevated,
                              ],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          top: 10,
                          end: 12,
                          child: IconButton.filledTonal(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                        PositionedDirectional(
                          start: 24,
                          end: 24,
                          bottom: 20,
                          child: Text(
                            welcome
                                ? l.roomWelcomeTitle(_room.name)
                                : _room.name,
                            textDirection: directionOf(_room.name),
                            textAlign: TextAlign.center,
                            style: Theme.of(sheetContext)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        24,
                        4,
                        24,
                        24,
                      ),
                      child: Column(
                        children: [
                          Text(
                            (_room.description ?? '').isEmpty
                                ? l.roomNoDescription
                                : _room.description!,
                            textDirection: directionOf(_room.description ?? ''),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppPalette.of(context).textSecondary,
                              fontSize: 16,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              child: Text(
                                welcome
                                    ? l.roomWelcomeContinue
                                    : l.roomInformationClose,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
            .animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
        child: child,
      ),
    );
  }

  Future<void> _showGroupInfo() async {
    final l = AppLocalizations.of(context);
    final room = _room;
    var groupUsers = room.members;
    if (_rooms != null) {
      try {
        groupUsers = await _rooms!.groupMembers(room.id);
      } catch (_) {
        // The current room occupants are still useful while offline.
      }
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (sheetContext) => ValueListenableBuilder<Room>(
        valueListenable: _roomState,
        builder: (_, room, _) => StatefulBuilder(
          builder: (sheetContext, setSheetState) => SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * .76,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: room.imageUrl == null
                                ? ColoredBox(
                                    color: AppPalette.of(context).surfaceHigh,
                                    child: Icon(Icons.graphic_eq_rounded),
                                  )
                                : BlurredNetworkImage(
                                    url: room.imageUrl!,
                                    fit: BoxFit.cover,
                                    error: const Icon(Icons.graphic_eq_rounded),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room.name,
                                textDirection: directionOf(room.name),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(sheetContext)
                                    .textTheme
                                    .titleMedium,
                              ),
                              const SizedBox(height: 4),
                              InkWell(
                                key: const ValueKey('room-info-id-copy'),
                                onTap: _copyRoomId,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    l.roomIdLabel(room.numericId),
                                    style: TextStyle(
                                      color: AppPalette.of(context)
                                          .textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.roomMembers),
                      trailing: Text(
                        '${_room.groupMemberCount}/${_room.groupCapacity} ›',
                      ),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        unawaited(_showRoomMembers());
                      },
                    ),
                    if (_isHost) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.favorite_rounded),
                        title: Text(l.roomFavoriteUsers),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          unawaited(_showFavoriteUsers());
                        },
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.shield_rounded),
                        title: Text(l.roomRestrictedUsers),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          unawaited(_manageRoomBans());
                        },
                      ),
                    ],
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: groupUsers.length.clamp(0, 8),
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, index) {
                          final user = groupUsers[index];
                          return InkWell(
                            onTap: () {
                              Navigator.pop(sheetContext);
                              unawaited(_showMemberProfile(user));
                            },
                            child: AvatarCircle(user: user, size: 48),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l.roomDescription,
                      style: Theme.of(sheetContext).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppPalette.of(context).surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        (room.description ?? '').isEmpty
                            ? l.roomNoDescription
                            : room.description!,
                        textDirection: directionOf(room.description ?? ''),
                        style: TextStyle(
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_room.isGroupMember ||
                        _room.groupJoinRequestPending ||
                        _room.groupInvitationPending ||
                        _room.groupJoinRequestStatus == 'declined')
                      Padding(
                        key: const ValueKey('room-membership-status'),
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _room.isGroupMember
                                ? Icons.check_circle_outline_rounded
                                : _room.groupJoinRequestStatus == 'declined'
                                ? Icons.cancel_outlined
                                : Icons.schedule_rounded,
                          ),
                          title: Text(l.roomMembershipStatus),
                          subtitle: Text(
                            _room.isGroupMember
                                ? l.roomJoinRequestAccepted
                                : _room.groupJoinRequestPending
                                ? l.roomJoinRequestPending
                                : _room.groupInvitationPending
                                ? l.roomMembershipInviteTitle
                                : l.roomJoinRequestDeclinedBody,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (!_isHost) ...[
                          RoomLikeButton(
                            liked: _liked,
                            onPressed: _savingFavorite
                                ? null
                                : () async {
                                    final update = _toggleFavorite();
                                    setSheetState(() {});
                                    await update;
                                    if (sheetContext.mounted) {
                                      setSheetState(() {});
                                    }
                                  },
                            backgroundColor: AppPalette.of(sheetContext)
                                .surfaceHigh,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                _room.isGroupMember ||
                                    _room.groupJoinRequestPending ||
                                    _rooms == null
                                ? null
                                : () async {
                                    try {
                                      if (_room.groupInvitationPending) {
                                        final invitations = await _rooms!
                                            .membershipInvitations();
                                        final invitation = invitations
                                            .where(
                                              (item) => item.roomId == room.id,
                                            )
                                            .firstOrNull;
                                        if (!mounted) return;
                                        if (invitation != null) {
                                          await showRoomMembershipInvitation(
                                            context,
                                            invitation,
                                          );
                                        }
                                        final latest = await _rooms!.show(
                                          room.id,
                                        );
                                        if (mounted) {
                                          setState(() => _room = latest);
                                        }
                                        if (sheetContext.mounted) {
                                          setSheetState(() {});
                                        }
                                        return;
                                      }
                                      final joined = await _rooms!.joinGroup(
                                        room.id,
                                      );
                                      if (!mounted) return;
                                      setState(() => _room = joined);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(l.roomJoinRequestSent),
                                        ),
                                      );
                                      if (sheetContext.mounted) {
                                        setSheetState(() {});
                                      }
                                    } catch (_) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(l.errorNetwork),
                                              ),
                                            );
                                      }
                                    }
                                  },
                            icon: Icon(
                              _room.isGroupMember
                                  ? Icons.check_rounded
                                  : _room.groupJoinRequestPending
                                  ? Icons.hourglass_top_rounded
                                  : Icons.group_add_rounded,
                            ),
                            label: Text(
                              _room.isGroupMember
                                  ? l.roomJoined
                                  : _room.groupJoinRequestPending
                                  ? l.roomJoinRequestPending
                                  : _room.groupInvitationPending
                                  ? l.roomMembershipInviteTitle
                                  : l.roomRequestMembership,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((_isHost || _isModerator) && _rooms != null) ...[
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.how_to_reg_rounded),
                        title: Text(l.roomJoinRequests),
                        trailing: Text('${_room.groupJoinRequestCount} ›'),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          unawaited(_showGroupRequests());
                        },
                      ),
                    ],
                    if (_room.isGroupMember && !_isHost && _rooms != null) ...[
                      const SizedBox(height: 12),
                      ListTile(
                        key: const ValueKey('room-leave-group'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.group_remove_rounded,
                          color: AppColors.danger,
                        ),
                        title: Text(l.roomLeaveGroup),
                        subtitle: Text(l.roomLeaveGroupBody),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          unawaited(_confirmLeaveGroup());
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showRoomMembers() async {
    final l = AppLocalizations.of(context);
    var groupUsers = _room.members;
    if (_rooms != null) {
      try {
        groupUsers = await _rooms!.groupMembers(_room.id);
      } catch (_) {}
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .7,
          child: Column(
            children: [
              Text(
                l.roomMembers,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: groupUsers.length,
                  itemBuilder: (_, index) {
                    final user = groupUsers[index];
                    return ListTile(
                      leading: AvatarCircle(user: user, size: 40),
                      title: Text(
                        user.name,
                        textDirection: directionOf(user.name),
                      ),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        unawaited(_showMemberProfile(user));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showGroupRequests() async {
    if (_rooms == null || !(_isHost || _isModerator)) return;
    final l = AppLocalizations.of(context);
    List<AppUser> pending;
    try {
      pending = await _rooms!.groupRequests(_room.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
      }
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, refresh) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * .7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.roomJoinRequests,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                if (pending.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l.roomNoJoinRequests),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: pending.length,
                      itemBuilder: (context, index) {
                        final user = pending[index];
                        return ListTile(
                          leading: AvatarCircle(user: user, size: 42),
                          title: Text(
                            user.name,
                            textDirection: directionOf(user.name),
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                tooltip: l.socialDecline,
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () async {
                                  try {
                                    await _rooms!.respondGroupRequest(
                                      _room.id,
                                      user.id,
                                      false,
                                    );
                                    pending.remove(user);
                                    if (sheetContext.mounted) refresh(() {});
                                  } catch (_) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        this.context,
                                      ).showSnackBar(
                                        SnackBar(content: Text(l.errorNetwork)),
                                      );
                                    }
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: l.socialAccept,
                                icon: const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.success,
                                ),
                                onPressed: () async {
                                  try {
                                    await _rooms!.respondGroupRequest(
                                      _room.id,
                                      user.id,
                                      true,
                                    );
                                    pending.remove(user);
                                    final latest = await _rooms!.show(_room.id);
                                    if (mounted) setState(() => _room = latest);
                                    if (sheetContext.mounted) refresh(() {});
                                  } catch (_) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        this.context,
                                      ).showSnackBar(
                                        SnackBar(content: Text(l.errorNetwork)),
                                      );
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showMemberActions(AppUser tapped) async {
    final auth = AuthScope.maybeOf(context);
    final seat = _room.seats
        .where((seat) => seat.user?.id == tapped.id)
        .firstOrNull;
    // A chat line may hold an older copy of this person.
    final user =
        seat?.user ??
        _room.members.where((member) => member.id == tapped.id).firstOrNull ??
        tapped;
    final isMe = user.isMe || auth?.publicId == user.id;
    if (isMe && seat == null) {
      await _showMemberProfile(user);
      return;
    }
    _dismissChatFocus();
    final l = AppLocalizations.of(context);
    final social = isMe || auth?.token == null
        ? null
        : SocialRepository(auth!.api);
    final profile = social
        ?.profile(user.id, preview: true)
        .then<SocialProfile?>(
          (profile) => profile,
          onError: (Object _, StackTrace _) => null,
        );
    final isPresent = _room.members.any((member) => member.id == user.id);
    final manages =
        _rooms != null &&
        isPresent &&
        !isMe &&
        (_isHost || _isModerator) &&
        !user.isHost;
    final managesSeat =
        manages && seat != null && (_isHost || !user.isModerator);
    final action = await showModalBottomSheet<String>(
      context: context,
      requestFocus: false,
      isScrollControlled: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (_) => RoomMemberCard(
        user: user,
        profile: profile,
        isMe: isMe,
        micOn: isMe && _micOn,
        canGift: isPresent && !isMe,
        canManage: manages,
        canSetRole: manages && _isHost,
        canInviteToSeat: manages && seat == null,
        canMute: managesSeat && !user.micMuted && !seat.micLocked,
        canRemoveFromSeat: managesSeat,
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'friend':
        var sent = false;
        try {
          await social!.sendFriendRequest(user.id);
          sent = true;
        } catch (_) {
          // The connection may have changed while the menu was open.
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                sent ? l.socialRequestSent : l.socialRequestUnavailable,
              ),
            ),
          );
        }
      case 'gift':
        await _openGifts(recipientId: user.id);
      case 'profile':
        await _showMemberProfile(user);
      case 'remove':
        if (_isHost || _isModerator) await _removeRoomMember(user);
      case 'my-mic':
        await _toggleMic();
      case 'leave-seat':
        await _confirmLeaveSeat();
      case 'mute' || 'seat-remove':
        await _manageSeatedMember(user, action!);
      case 'mention':
        final draft = _chatController.text.trimRight();
        _chatController.text =
            '${draft.isEmpty ? '' : '$draft '}@${user.name} ';
        _chatController.selection = TextSelection.collapsed(
          offset: _chatController.text.length,
        );
        _chatFocusNode.requestFocus();
      case 'invite-speaker' || 'moderator' || 'group-member':
        await _runMemberAction(user, action!);
    }
  }

  Future<void> _manageSeatedMember(AppUser user, String action) async {
    final l = AppLocalizations.of(context);
    // They may have moved while the menu was open.
    final seat = _room.seats
        .where((seat) => seat.user?.id == user.id)
        .firstOrNull;
    if (_rooms == null || seat == null) return;
    try {
      final room = action == 'mute'
          ? await _rooms!.muteSeat(_room.id, seat.index)
          : await _rooms!.removeFromSeat(_room.id, user.id);
      if (mounted) setState(() => _room = room);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
      }
    }
  }

  Future<void> _showMemberProfile(AppUser user) async {
    final recipientId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (sheetContext) => RoomProfilePanel(
        userId: user.id,
        initialCompact: true,
        onClose: () => Navigator.pop(sheetContext),
        onGift: (id) => Navigator.pop(sheetContext, id),
      ),
    );
    if (recipientId != null && mounted) {
      await _openGifts(recipientId: recipientId);
    }
  }

  Future<void> _showMessages() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppPalette.of(context).bgElevated,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * .82,
      child: const MessagesScreen(),
    ),
  );

  Future<void> _copyRoomId() async {
    await Clipboard.setData(ClipboardData(text: _room.id));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).roomIdCopied)),
      );
    }
  }

  Future<void> _openTools() async {
    _dismissChatFocus();
    final tool = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => const RoomToolsSheet(),
    );
    if (!mounted) return;
    switch (tool) {
      case 'game':
        await _openGames();
      case 'music':
        await _openMusic();
      case 'effects':
        await _openGifts();
      case 'effect-settings':
        await showRoomEffectSettings(context);
      case 'more':
        await _moreMenu();
    }
  }

  Future<void> _moreMenu() async {
    final l = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (AppearanceScope.maybeOf(context) != null)
              ListTile(
                key: const ValueKey('room-appearance'),
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text(l.appearanceTitle),
                onTap: () => Navigator.pop(sheetContext, 'appearance'),
              ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(l.roomInformation),
              onTap: () => Navigator.pop(sheetContext, 'info'),
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: Text(l.roomShareLink),
              onTap: () => Navigator.pop(sheetContext, 'share'),
            ),
            if (_isHost || _isModerator)
              ListTile(
                leading: const Icon(Icons.emoji_events_outlined),
                title: Text(l.roomBattleTitle),
                onTap: () => Navigator.pop(sheetContext, 'challenge'),
              ),
            if (_isHost)
              ListTile(
                leading: const Icon(Icons.settings_rounded),
                title: Text(l.roomSettingsTitle),
                onTap: () => Navigator.pop(sheetContext, 'settings'),
              ),
            if (_isHost || _isModerator)
              ListTile(
                leading: const Icon(Icons.manage_accounts_rounded),
                title: Text(l.roomManageMembers),
                onTap: () => Navigator.pop(sheetContext, 'members'),
              ),
            if (_isHost || _isModerator)
              ListTile(
                leading: const Icon(Icons.person_off_outlined),
                title: Text(l.roomRestrictedUsers),
                onTap: () => Navigator.pop(sheetContext, 'restrictions'),
              ),
            if (_isHost || _isModerator)
              ListTile(
                leading: const Icon(Icons.pin_rounded),
                title: Text(l.roomPinSettings),
                subtitle: _room.requiresPin ? Text(l.roomPinProtected) : null,
                onTap: () => Navigator.pop(sheetContext, 'pin'),
              ),
            ListTile(
              leading: const Icon(
                Icons.logout_rounded,
                color: AppColors.danger,
              ),
              title: Text(l.roomLeaveRoom),
              onTap: () => Navigator.pop(sheetContext, 'leave'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'info') await _showRoomInfo();
    if (!mounted) return;
    if (action == 'appearance') {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const AppearanceSettingsScreen()),
      );
    }
    if (action == 'share') {
      await Clipboard.setData(
        ClipboardData(text: RoomShareLink.forRoom(_room.id)),
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.roomLinkCopied)));
      }
    }
    if (action == 'challenge') await _challengeKey.currentState?.manage();
    if (action == 'settings') await _roomSettings();
    if (action == 'members') await _manageMembers();
    if (action == 'restrictions') await _manageRoomBans();
    if (action == 'pin') await _managePin();
    if (action == 'leave') await _showExitChoices();
  }

  Future<void> _manageMembers() async {
    final l = AppLocalizations.of(context);
    final user = await showModalBottomSheet<AppUser>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.65,
          child: ListView(
            children: [
              ListTile(title: Text(l.roomManageMembers)),
              for (final member in _room.members)
                ListTile(
                  leading: AvatarCircle(user: member, size: 38),
                  title: Text(
                    member.name,
                    textDirection: directionOf(member.name),
                  ),
                  trailing: member.isHost || member.isMe
                      ? null
                      : const Icon(Icons.more_horiz_rounded),
                  onTap: member.isHost || member.isMe
                      ? null
                      : () => Navigator.pop(sheetContext, member),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && user != null) await _waitingAction(user);
  }

  Future<void> _changeRoomImage(String kind, {bool inSettings = false}) async {
    final choice = kind == 'background'
        ? await showRoomBackgroundPicker(context)
        : null;
    if (kind == 'background' && choice == null) return;
    final file = choice == null || choice.isCustom
        ? await ImagePicker().pickImage(
            source: ImageSource.gallery,
            imageQuality: 88,
            maxWidth: 3000,
            maxHeight: 3000,
          )
        : null;
    if (file == null && (choice == null || choice.isCustom)) return;
    if (!mounted || _rooms == null) return;
    final source = file == null ? null : await file.readAsBytes();
    if (!mounted) return;
    final cropped = file == null
        ? null
        : await cropImage(
            context,
            source!,
            aspectRatio: kind == 'background' ? 16 / 9 : 1,
          );
    if (file != null && cropped == null) return;
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    if (!inSettings) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.roomImageUploading)));
    }
    try {
      final room = await _rooms!.uploadRoomImage(
        _room.id,
        choice != null && !choice.isCustom
            ? (await rootBundle.load(choice.assetPath!)).buffer.asUint8List()
            : cropped!,
        choice != null && !choice.isCustom ? choice.filename : 'room.png',
        kind,
      );
      if (mounted) {
        setState(() => _room = room);
        if (!inSettings) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.roomImageUpdated)));
        }
      }
    } catch (_) {
      if (inSettings) rethrow;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.roomImageUploadFailed)));
      }
    }
  }

  Future<void> _refreshRoomState() async {
    if (_rooms == null || _seatRequestInFlight || _leaving || !mounted) return;
    try {
      final state = await _rooms!.roomState(_room.id);
      final room = state.room;
      if (!mounted || _seatRequestInFlight || _leaving) return;
      if (_entered && !room.members.any((member) => member.isMe)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).roomYouWereRemoved),
          ),
        );
        _exitRoom();
      } else if (room.isClosed) {
        _exitRoom();
      } else if (room.stateVersion >= _room.stateVersion) {
        if (_room.music != null && room.music == null) {
          final audio = RoomMusicAudioScope.maybeOf(context);
          if (audio != null) unawaited(audio.stop());
        }
        setState(() => _room = room);
        if (state.invitation case final offer?) {
          unawaited(_showSpeakerInvitation(offer));
        }
      }
    } catch (_) {}
  }

  Future<void> _showSpeakerInvitation(RoomSpeakerInvitation offer) async {
    if (_speakerDialogOpen ||
        _lastSpeakerOffer == offer.token ||
        _roomRoute?.isCurrent == false ||
        !_entered ||
        _leaving) {
      return;
    }
    _speakerDialogOpen = true;
    _lastSpeakerOffer = offer.token;
    final roomId = _room.id;
    final l = AppLocalizations.of(context);
    _chatFocusNode.unfocus();
    bool? accepted;
    try {
      accepted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) => AlertDialog(
          title: Text(l.roomSpeakerInviteTitle),
          content: Text(l.roomSpeakerInviteBody(offer.invitedBy)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(l.roomSpeakerIgnore),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(l.roomSpeakerAccept),
            ),
          ],
        ),
      );
      if (!mounted || _leaving || _room.id != roomId) return;
      if (accepted == true && _seatRequestInFlight) return;
      if (accepted == true) _seatRequestInFlight = true;
      try {
        final updated = await _rooms!.respondToSpeakerInvitation(
          roomId,
          offer.token,
          accepted == true,
        );
        if (mounted && !_leaving && accepted == true) {
          setState(() {
            _room = updated;
            _micOn = false;
          });
        }
      } finally {
        if (accepted == true) _seatRequestInFlight = false;
      }
    } catch (_) {
      if (mounted && accepted == true) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.roomSpeakerUnavailable)));
      }
    } finally {
      _speakerDialogOpen = false;
    }
  }

  Future<void> _refreshMessages() async {
    if (_rooms == null || _messageRefreshing || !mounted) return;
    _messageRefreshing = true;
    try {
      final messages = await _rooms!.messages(_room.id);
      if (mounted) {
        final knownIds = _messages.map((message) => message.id).toSet();
        final fresh = messages
            .where((message) => !knownIds.contains(message.id))
            .toList();
        setState(() => _messages = mergeChatMessages(messages, _messages));
        for (final message in fresh) {
          if (message.isEffect) _showEffect(message);
          if (message.isGift) _receiveGift(message);
        }
      }
    } catch (_) {
    } finally {
      _messageRefreshing = false;
    }
  }

  bool _isReservedForMe(Seat seat) =>
      seat.reservedForId != null &&
      seat.reservedForId == AuthScope.maybeOf(context)?.publicId;

  Future<void> _takeSeat(Seat seat) async {
    if (_rooms == null || _seatRequestInFlight || _leaving) {
      return;
    }
    final joined = await _joined.future;
    if (!mounted ||
        !joined ||
        !(seat.isOpen ||
            (seat.user == null && (_isHost || _isReservedForMe(seat)))) ||
        _seatRequestInFlight ||
        _leaving) {
      return;
    }
    final previousRoom = _room;
    final knownMe = _room.seats
        .map((seat) => seat.user)
        .followedBy(_room.members)
        .whereType<AppUser>()
        .where((user) => user.isMe)
        .firstOrNull;
    final auth = AuthScope.of(context);
    final me =
        knownMe ??
        (auth.publicId == null
            ? null
            : AppUser(
                id: auth.publicId!,
                name: auth.name ?? '',
                level: auth.level,
                isMe: true,
              ));
    _seatRequestInFlight = true;
    if (me != null) {
      setState(
        () => _room = _room.copyWith(
          seats: _room.seats
              .map(
                (current) => current.index == seat.index
                    ? current.copyWith(user: me.copyWith(micMuted: true))
                    : current.user?.isMe == true
                    ? current.copyWith(clearUser: true)
                    : current,
              )
              .toList(growable: false),
        ),
      );
    }
    try {
      final room = await _rooms!.takeSeat(_room.id, seat.index);
      if (mounted) {
        setState(() {
          _room = room;
          _micOn = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _room = previousRoom);
    } finally {
      _seatRequestInFlight = false;
    }
  }

  Future<void> _leaveSeat({bool reserve = false}) async {
    if (_seatRequestInFlight || _leaving) return;
    final occupied = _room.seats.any((seat) => seat.user?.isMe == true);
    if (!occupied) return;
    final previousRoom = _room;
    final previousMicOn = _micOn;
    _seatRequestInFlight = true;
    setState(() {
      _micOn = false;
      _room = _room.copyWith(
        seats: _room.seats
            .map(
              (seat) => seat.user?.isMe == true
                  ? seat.copyWith(clearUser: true)
                  : seat,
            )
            .toList(growable: false),
      );
    });
    if (_rooms == null) {
      _seatRequestInFlight = false;
      return;
    }
    try {
      final room = await _rooms!.leaveSeat(_room.id, reserve: reserve);
      if (mounted) setState(() => _room = room);
    } catch (_) {
      if (mounted) {
        setState(() {
          _room = previousRoom;
          _micOn = previousMicOn;
        });
      }
    } finally {
      _seatRequestInFlight = false;
    }
  }

  Future<void> _confirmLeaveSeat() async {
    if (_seatLeaveDialogOpen || _seatRequestInFlight || _leaving) return;
    _dismissChatFocus();
    _seatLeaveDialogOpen = true;
    final l = AppLocalizations.of(context);
    final canReserve = _isHost || _isModerator;
    // null stays seated; otherwise whether the seat is kept for this person.
    final reserve = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('room-leave-seat-confirm'),
        title: Text(l.roomLeaveSeatConfirmTitle),
        content: Text(
          canReserve
              ? '${l.roomLeaveSeatConfirmBody}\n\n${l.roomLeaveSeatKeepBody}'
              : l.roomLeaveSeatConfirmBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l.commonCancel),
          ),
          if (canReserve)
            OutlinedButton.icon(
              key: const ValueKey('room-leave-seat-reserve'),
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.lock_rounded, size: 18),
              label: Text(l.roomLeaveSeatReserve),
            ),
          FilledButton(
            key: const ValueKey('room-leave-seat-open'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(canReserve ? l.roomLeaveSeatOpen : l.roomLeaveSeat),
          ),
        ],
      ),
    );
    _seatLeaveDialogOpen = false;
    if (reserve != null && mounted) await _leaveSeat(reserve: reserve);
  }

  Future<void> _seatAction(Seat seat, {bool manage = false}) async {
    final isHost = _isHost;
    final canModerate = isHost || _isModerator;
    if (seat.user?.isMe == true && (!manage || !canModerate)) {
      return _showMemberActions(seat.user!);
    }
    final l = AppLocalizations.of(context);
    final viewerId = AuthScope.maybeOf(context)?.publicId;
    final isCourtSeat =
        _room.roomType == 'courtroom' && seat.index <= courtroomRoles.length;
    final isWeddingSeat = _room.roomType == 'wedding' && seat.index <= 2;
    final assigned = isCourtSeat
        ? _room.courtroomRoles[courtroomRoles[seat.index - 1]]
        : isWeddingSeat
        ? (seat.index == 1 ? _room.weddingGroom : _room.weddingBride)
        : null;
    final reserved =
        (isCourtSeat || isWeddingSeat) &&
        (assigned == null || assigned.id != viewerId);
    if (!canModerate) {
      if (reserved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isCourtSeat ? l.roomCourtReserved : l.roomWeddingReserved,
            ),
          ),
        );
        return;
      }
      return _takeSeat(seat);
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (seat.user == null &&
                !reserved &&
                (!seat.locked || isHost || _isReservedForMe(seat)))
              ListTile(
                leading: const Icon(Icons.event_seat_rounded),
                title: Text(l.roomTakeSeat),
                onTap: () => Navigator.pop(context, 'take'),
              ),
            if (seat.user?.isMe == true)
              ListTile(
                leading: const Icon(Icons.event_seat_outlined),
                title: Text(l.roomLeaveSeat),
                onTap: () => Navigator.pop(context, 'leave-seat'),
              ),
            if (seat.user == null)
              ListTile(
                leading: Icon(
                  seat.locked ? Icons.lock_open_rounded : Icons.lock_rounded,
                ),
                title: Text(seat.locked ? l.roomUnlockSeat : l.roomLockSeat),
                onTap: () => Navigator.pop(context, 'lock'),
              ),
            if (seat.user != null)
              ListTile(
                leading: const Icon(Icons.person_rounded),
                title: Text(l.roomViewProfile),
                onTap: () => Navigator.pop(context, 'profile'),
              ),
            if (seat.user != null && !seat.user!.isHost && !seat.user!.isMe)
              ListTile(
                leading: const Icon(Icons.group_add_rounded),
                title: Text(l.roomInviteMembership),
                onTap: () => Navigator.pop(context, 'group-member'),
              ),
            if (seat.user != null &&
                !seat.user!.isHost &&
                !seat.user!.isMe &&
                (isHost || !seat.user!.isModerator))
              ListTile(
                leading: const Icon(Icons.event_seat_outlined),
                title: Text(l.roomRemoveFromSeat),
                onTap: () => Navigator.pop(context, 'seat-remove'),
              ),
            if (seat.user != null && !seat.user!.isHost && !seat.user!.isMe)
              ListTile(
                leading: const Icon(
                  Icons.person_remove_rounded,
                  color: AppColors.danger,
                ),
                title: Text(l.roomRemoveMember),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
            if (seat.user != null &&
                !seat.user!.isMe &&
                !seat.user!.micMuted &&
                (!seat.user!.isHost || isHost))
              ListTile(
                leading: const Icon(Icons.mic_off_rounded),
                title: Text(l.roomMuteMember),
                onTap: () => Navigator.pop(context, 'mute'),
              ),
            if (seat.user == null ||
                (!seat.user!.isHost && !seat.user!.isModerator || isHost))
              ListTile(
                key: ValueKey('room-seat-mic-lock-${seat.index}'),
                leading: Icon(
                  seat.micLocked ? Icons.mic_rounded : Icons.mic_off_rounded,
                ),
                title: Text(
                  seat.micLocked
                      ? l.roomUnlockMicrophone
                      : l.roomLockMicrophone,
                ),
                onTap: () => Navigator.pop(context, 'mic-lock'),
              ),
            if (isCourtSeat || isWeddingSeat)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(
                  isCourtSeat ? l.roomCourtManage : l.roomWeddingManage,
                ),
                onTap: () => Navigator.pop(context, 'roles'),
              ),
            if (isHost && seat.user != null && !seat.user!.isHost)
              ListTile(
                leading: Icon(
                  seat.user!.isModerator
                      ? Icons.shield_outlined
                      : Icons.shield_rounded,
                ),
                title: Text(
                  seat.user!.isModerator
                      ? l.roomRemoveModerator
                      : l.roomMakeModerator,
                ),
                onTap: () => Navigator.pop(context, 'moderator'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'take') return _takeSeat(seat);
    if (action == 'leave-seat') return _confirmLeaveSeat();
    if (action == 'seat-remove') return _manageSeatedMember(seat.user!, action);
    if (action == 'roles') {
      return isCourtSeat ? _courtroomRoles() : _weddingRoles();
    }
    if (action == 'profile') {
      await _showMemberProfile(seat.user!);
      return;
    }
    if (action == 'remove' || action == 'ban') {
      await _removeRoomMember(seat.user!);
      return;
    }
    try {
      final room = switch (action) {
        'mic-lock' => await _rooms!.lockSeatMicrophone(
          _room.id,
          seat.index,
          locked: !seat.micLocked,
        ),
        'group-member' => await _rooms!.grantGroupMembership(
          _room.id,
          seat.user!.id,
        ),
        'lock' => await _rooms!.lockSeat(
          _room.id,
          seat.index,
          locked: !seat.locked,
        ),
        'mute' => await _rooms!.muteSeat(_room.id, seat.index),
        'moderator' => await _rooms!.setModerator(
          _room.id,
          seat.user!.id,
          !seat.user!.isModerator,
        ),
        _ => await _rooms!.removeMember(_room.id, seat.user!.id),
      };
      if (mounted) setState(() => _room = room);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
      }
    }
  }

  bool get _isSeatedJudge =>
      _room.roomType == 'courtroom' &&
      _room.courtroomRoles['judge']?.id ==
          AuthScope.maybeOf(context)?.publicId &&
      _room.seats.any((seat) => seat.index == 1 && seat.user?.isMe == true);

  Future<void> _waitingAction(AppUser user) async {
    final canModerate = _isHost || _isModerator;
    final canInvite =
        !_room.seats.any((seat) => seat.user?.id == user.id) &&
        (canModerate ||
            (_isSeatedJudge &&
                _room.courtroomRoles.values.any(
                  (person) => person?.id == user.id,
                )));
    if ((!canModerate && !canInvite) ||
        user.isHost ||
        user.isMe ||
        _rooms == null) {
      return;
    }
    final l = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canInvite)
              ListTile(
                key: const ValueKey('room-invite-speaker'),
                leading: const Icon(Icons.record_voice_over_outlined),
                title: Text(l.roomInviteToSpeak),
                onTap: () => Navigator.pop(sheetContext, 'invite-speaker'),
              ),
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: Text(l.roomViewProfile),
              onTap: () => Navigator.pop(sheetContext, 'profile'),
            ),
            if (_isHost)
              ListTile(
                leading: const Icon(Icons.shield_rounded),
                title: Text(
                  user.isModerator
                      ? l.roomRemoveModerator
                      : l.roomMakeModerator,
                ),
                onTap: () => Navigator.pop(sheetContext, 'moderator'),
              ),
            if (canModerate)
              ListTile(
                leading: const Icon(Icons.group_add_rounded),
                title: Text(l.roomInviteMembership),
                onTap: () => Navigator.pop(sheetContext, 'group-member'),
              ),
            if (canModerate)
              ListTile(
                leading: const Icon(
                  Icons.person_remove_rounded,
                  color: AppColors.danger,
                ),
                title: Text(l.roomRemoveMember),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'profile') {
      await _showMemberProfile(user);
      return;
    }
    if (action == 'remove' || action == 'ban') {
      await _removeRoomMember(user);
      return;
    }
    await _runMemberAction(user, action);
  }

  Future<void> _runMemberAction(AppUser user, String action) async {
    if (_rooms == null) return;
    final l = AppLocalizations.of(context);
    try {
      if (action == 'invite-speaker') {
        await _rooms!.inviteSpeaker(_room.id, user.id);
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.roomSpeakerInviteSent)));
        }
        return;
      }
      if (action == 'group-member') {
        final room = await _rooms!.grantGroupMembership(_room.id, user.id);
        if (mounted) {
          setState(() => _room = room);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.roomMembershipInviteSent)));
        }
        return;
      }
      final room = switch (action) {
        'moderator' => await _rooms!.setModerator(
          _room.id,
          user.id,
          !user.isModerator,
        ),
        _ => await _rooms!.removeMember(_room.id, user.id),
      };
      if (mounted) setState(() => _room = room);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 'invite-speaker'
                  ? l.roomSpeakerUnavailable
                  : l.errorNetwork,
            ),
          ),
        );
      }
    }
  }

  Future<int?> _chooseRestrictionDuration({required bool includeInstant}) {
    final l = AppLocalizations.of(context);
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text(l.roomKickDuration)),
            for (final choice in [
              if (includeInstant) (0, l.roomKickInstant),
              (5, l.roomKickFiveMinutes),
              (15, l.roomKickFifteenMinutes),
              (60, l.roomKickHour),
              (1440, l.roomKickDay),
              (-1, l.roomBanPermanent),
            ])
              ListTile(
                leading: const Icon(
                  Icons.person_remove_rounded,
                  color: AppColors.danger,
                ),
                title: Text(choice.$2),
                onTap: () => Navigator.pop(sheetContext, choice.$1),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeRoomMember(AppUser user) async {
    if (_rooms == null) return;
    final l = AppLocalizations.of(context);
    final minutes = await _chooseRestrictionDuration(includeInstant: true);
    if (minutes == null || !mounted) return;
    try {
      final room = minutes < 0
          ? await _rooms!.banMember(_room.id, user.id, permanent: true)
          : await _rooms!.removeMember(
              _room.id,
              user.id,
              durationMinutes: minutes,
            );
      if (mounted) setState(() => _room = room);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
      }
    }
  }

  Future<void> _courtroomRoles() async {
    if (_rooms == null || !(_isHost || _isModerator)) return;
    final roles = await showCourtroomRolesSheet(context, room: _room);
    if (roles == null || !mounted) return;
    try {
      final updated = await _rooms!.courtroomRoles(_room.id, roles);
      if (mounted) setState(() => _room = updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorUnexpected)),
        );
      }
    }
  }

  Future<void> _weddingRoles() async {
    if (_rooms == null || !(_isHost || _isModerator)) return;
    final l = AppLocalizations.of(context);
    final members = _room.members;
    var groom = members.any((u) => u.id == _room.weddingGroom?.id)
        ? _room.weddingGroom?.id
        : null;
    var bride = members.any((u) => u.id == _room.weddingBride?.id)
        ? _room.weddingBride?.id
        : null;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (sheet) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.roomWeddingManage,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  l.roomWeddingHint,
                  style: TextStyle(color: AppPalette.of(context).textSecondary),
                ),
                const SizedBox(height: 20),
                for (final role in ['groom', 'bride'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(
                        'wedding-role-$role-${role == 'groom' ? groom : bride}',
                      ),
                      initialValue: role == 'groom' ? groom ?? '' : bride ?? '',
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: role == 'groom'
                            ? l.roomWeddingGroom
                            : l.roomWeddingBride,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(l.roomWeddingUnassigned),
                        ),
                        for (final user in members)
                          DropdownMenuItem(
                            value: user.id,
                            enabled:
                                user.id != (role == 'groom' ? bride : groom),
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => update(() {
                        final selected = value == '' ? null : value;
                        if (role == 'groom') {
                          groom = selected;
                        } else {
                          bride = selected;
                        }
                      }),
                    ),
                  ),
                FilledButton(
                  onPressed: () => Navigator.pop(sheet, true),
                  child: Text(l.engagementSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved != true || !mounted) return;
    try {
      final updated = await _rooms!.weddingRoles(
        _room.id,
        groomId: groom,
        brideId: bride,
      );
      if (mounted) setState(() => _room = updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorUnexpected)));
      }
    }
  }

  Future<void> _roomSettings() async {
    if (!_isHost || _rooms == null) return;
    await showRoomSettingsSheet(
      context,
      room: _room,
      rooms: _rooms!,
      onSaved: (room) {
        if (mounted) setState(() => _room = room);
      },
      onAction: (action) async {
        if (action == 'pin') await _managePin(inSettings: true);
        if (action == 'bans') await _manageRoomBans();
        if (action == 'image' || action == 'background') {
          await _changeRoomImage(action, inSettings: true);
        }
        if (action == 'close') await _closeRoom();
        return _room;
      },
    );
  }

  Future<void> _managePin({bool inSettings = false}) async {
    if (_rooms == null || !(_isHost || _isModerator)) return;
    final l = AppLocalizations.of(context);
    final pin = await showRoomPinDialog(
      context,
      management: true,
      protected: _room.requiresPin,
      loadCurrentPin: () => _rooms!.pinDetails(_room.id),
    );
    if (!mounted || pin == null) return;
    try {
      final room = await _rooms!.updatePin(
        _room.id,
        pin: pin.isEmpty ? null : pin,
      );
      if (!mounted) return;
      setState(() => _room = room);
      if (!inSettings) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pin.isEmpty ? l.roomPinRemoved : l.roomPinSaved),
          ),
        );
      }
    } catch (_) {
      if (inSettings) rethrow;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
      }
    }
  }

  void _exitRoom({bool keepMusic = false}) {
    if (!mounted || _allowPop) return;
    final audio = RoomMusicAudioScope.maybeOf(context);
    if (!keepMusic && audio != null) unawaited(audio.stop());
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _showExitChoices() async {
    if (_leaving || _leaveDialogOpen || _seatRequestInFlight) return;
    _leaveDialogOpen = true;
    final l = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.roomLeaveConfirmTitle,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 22),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ExitChoice(
                        key: const ValueKey('room-exit-keep'),
                        icon: Icons.bookmark_add_outlined,
                        label: l.roomKeepGroup,
                        description: l.roomKeepGroupBody,
                        onTap: () => Navigator.pop(sheetContext, 'keep'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ExitChoice(
                        key: const ValueKey('room-exit-leave'),
                        icon: Icons.logout_rounded,
                        label: l.roomLeaveRoom,
                        description: l.roomLeaveRoomKeepMembership,
                        onTap: () => Navigator.pop(sheetContext, 'leave'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isHost) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, 'close'),
                  icon: const Icon(Icons.power_settings_new_rounded),
                  label: Text(l.roomCloseRoom),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    _leaveDialogOpen = false;
    if (!mounted) return;
    if (action == 'keep') await _keepGroupAndExit();
    if (action == 'leave') await _leaveRoom(confirm: false);
    if (action == 'close') await _closeRoom();
  }

  Future<void> _keepGroupAndExit() async {
    if (_leaving || _seatRequestInFlight) return;
    if (_rooms == null) return _exitRoom(keepMusic: true);
    setState(() => _leaving = true);
    try {
      if (!await _joined.future) throw StateError('Room join failed');
      // Keeping a floating room does not follow it or grant group membership.
      if (!mounted) return;
      final bubble = RoomBubbleScope.maybeOf(context);
      if (bubble == null) {
        await _rooms!.leave(_room.id);
      } else {
        bubble.minimize(_room);
      }
      _exitRoom(keepMusic: true);
    } catch (_) {
      if (mounted) {
        setState(() => _leaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    }
  }

  Future<void> _confirmLeaveGroup() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.roomLeaveGroup),
        content: Text(l.roomLeaveGroupBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.roomLeaveGroup),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _leaveGroupAndExit();
  }

  Future<void> _leaveGroupAndExit() async {
    if (_leaving || _seatRequestInFlight) return;
    if (_rooms == null) return _exitRoom();
    setState(() => _leaving = true);
    try {
      await _joined.future;
      await _rooms!.leaveGroup(_room.id);
      if (!mounted) return;
      RoomBubbleScope.maybeOf(context)?.clear(roomId: _room.id);
      _exitRoom();
    } catch (_) {
      if (mounted) {
        setState(() => _leaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).roomLeaveFailed)),
        );
      }
    }
  }

  Future<void> _closeRoom() async {
    if (!_isHost || _rooms == null || _leaving) return;
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.roomCloseConfirmTitle),
        content: Text(l.roomCloseConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.roomCloseRoom),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _leaving = true);
    try {
      await _rooms!.close(_room.id);
      if (!mounted) return;
      RoomBubbleScope.maybeOf(context)?.clear(roomId: _room.id);
      _exitRoom();
    } catch (_) {
      if (mounted) {
        setState(() => _leaving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
      }
    }
  }

  Future<void> _leaveRoom({bool confirm = true}) async {
    if (_leaving || _leaveDialogOpen || _seatRequestInFlight) return;
    final l = AppLocalizations.of(context);
    _leaveDialogOpen = confirm;
    final confirmed =
        !confirm ||
        (await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(l.roomLeaveConfirmTitle),
                content: Text(
                  _room.seats.any((seat) => seat.user?.isMe == true)
                      ? l.roomLeaveConfirmBody
                      : l.roomLeaveAudienceConfirmBody,
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(l.commonCancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(l.roomLeaveRoom),
                  ),
                ],
              ),
            ) ??
            false);
    _leaveDialogOpen = false;
    if (confirmed != true || !mounted) return;
    setState(() => _leaving = true);
    if (_rooms == null) {
      _exitRoom();
      return;
    }
    try {
      // A late join response must not re-add us after a successful leave.
      await _joined.future;
      await _rooms!.leave(_room.id);
      if (!mounted) return;
      RoomBubbleScope.maybeOf(context)?.clear(roomId: _room.id);
      _exitRoom();
    } catch (_) {
      if (mounted) {
        setState(() => _leaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).roomLeaveFailed)),
        );
      }
    }
  }

  Future<void> _manageRoomBans() async {
    final l = AppLocalizations.of(context);
    List<RoomRestriction> users;
    try {
      users = await _rooms!.bannedUsers(_room.id);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .75,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(title: Text(l.roomRestrictedUsers)),
                if (users.isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      8,
                      24,
                      24,
                    ),
                    child: Text(l.roomNoBannedUsers),
                  ),
                for (final restriction in users)
                  ListTile(
                    leading: AvatarCircle(user: restriction.user, size: 40),
                    title: Text(
                      restriction.user.name,
                      textDirection: directionOf(restriction.user.name),
                    ),
                    subtitle: Text(
                      restriction.expiresAt == null
                          ? l.roomBanPermanent
                          : l.roomRemovedUntil(
                              '${MaterialLocalizations.of(context).formatShortDate(restriction.expiresAt!.toLocal())} '
                              '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(restriction.expiresAt!.toLocal()))}',
                            ),
                    ),
                    onTap: () async {
                      final duration = await _chooseRestrictionDuration(
                        includeInstant: false,
                      );
                      if (duration == null ||
                          !mounted ||
                          !sheetContext.mounted) {
                        return;
                      }
                      try {
                        final room = await _rooms!.banMember(
                          _room.id,
                          restriction.user.id,
                          durationMinutes: duration < 0 ? null : duration,
                          permanent: duration < 0,
                        );
                        if (mounted) setState(() => _room = room);
                        final updated = await _rooms!.bannedUsers(room.id);
                        if (sheetContext.mounted) {
                          setSheetState(() => users = updated);
                        }
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(l.errorNetwork)),
                          );
                        }
                      }
                    },
                    trailing: TextButton(
                      onPressed: () async {
                        try {
                          await _rooms!.unban(_room.id, restriction.user.id);
                          setSheetState(
                            () => users = [...users]..remove(restriction),
                          );
                        } catch (_) {}
                      },
                      child: Text(l.roomUnban),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showFavoriteUsers() async {
    if (!_isHost || _rooms == null) return;
    final l = AppLocalizations.of(context);
    List<AppUser> users;
    try {
      users = await _rooms!.favoriteUsers(_room.id);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .75,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(l.roomFavoriteUsers)),
              if (users.isEmpty) ListTile(title: Text(l.roomNoFavoriteUsers)),
              for (final user in users)
                ListTile(
                  leading: AvatarCircle(user: user, size: 40),
                  title: Text(user.name, textDirection: directionOf(user.name)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    unawaited(_showMemberProfile(user));
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleMic() async {
    if (_micRequestInFlight) return;
    final me = _room.seats
        .map((seat) => seat.user)
        .whereType<AppUser>()
        .where((user) => user.isMe)
        .firstOrNull;
    if (_rooms != null && (me == null || me.micLocked)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            me?.micLocked == true
                ? AppLocalizations.of(context).roomMicrophoneLockedBody
                : AppLocalizations.of(context).roomTakeSeatForMic,
          ),
        ),
      );
      return;
    }
    final next = !_micOn;
    if (_rooms == null) {
      setState(() => _micOn = next);
      return;
    }
    _micRequestInFlight = true;
    try {
      final room = await _rooms!.microphone(_room.id, muted: !next);
      if (mounted) {
        setState(() {
          _room = room;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      _micRequestInFlight = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    roomMusicRouteObserver.unsubscribe(this);
    roomBubbleRouteObserver.removeListener(_onRoomRouteChanged);
    unawaited(_realtime?.dispose());
    _chatController.dispose();
    _roomState.dispose();
    _chatFocusNode.dispose();
    _scrollController.dispose();
    _stageScrollController.dispose();
    _giftTimer?.cancel();
    _rewardTimer?.cancel();
    _gameRequestTimer?.cancel();
    _activeGamesTimer?.cancel();
    _messageRefreshTimer?.cancel();
    _stateRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    _chatController.clear();
    if (_rooms == null) {
      setState(
        () => _messages = [
          ..._messages,
          ChatMessage(sender: MockRepository.me, text: text),
        ],
      );
    } else {
      final auth = AuthScope.of(context);
      final pending = ChatMessage(
        sender: AppUser(
          id: auth.publicId ?? '',
          name: auth.name ?? '',
          level: auth.level,
          isMe: true,
        ),
        text: text,
      );
      setState(() => _messages = [..._messages, pending]);
      _scrollToNewest();
      try {
        final message = await _rooms!.sendMessage(_room.id, text);
        if (mounted) {
          setState(() {
            _messages = confirmChatMessage(_messages, pending, message);
          });
        }
      } catch (_) {
        if (mounted) {
          setState(
            () => _messages = _messages
                .where((item) => !identical(item, pending))
                .toList(growable: false),
          );
          _chatController.text = text;
        }
        return;
      }
    }
    _scrollToNewest();
  }

  void _scrollToNewest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      // The feed is reversed, so "newest" is offset 0.
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _receiveGift(ChatMessage message) {
    final chain = _combos.record(message, DateTime.now());
    if (chain > 0) _showGift(LiveGift.fromMessage(message), chain: chain);
  }

  void _showGift(LiveGift gift, {int chain = 1}) {
    if (!mounted) return;
    final challenge = _challengeKey.currentState;
    if (challenge != null) unawaited(challenge.load());
    final playing = _liveGift;
    if (chain > 1 && playing != null && _sameGift(playing, gift)) {
      // A combo raises the count on the animation that is already running.
      setState(() => _chain = chain);
      return;
    }
    if (chain > 1) {
      final waiting = _celebrations.indexWhere(
        (next) => next.gift != null && _sameGift(next.gift!, gift),
      );
      if (waiting >= 0) {
        _celebrations[waiting] = (gift: gift, effect: null, chain: chain);
        return;
      }
    }
    _celebrate((gift: gift, effect: null, chain: chain));
  }

  bool _sameGift(LiveGift a, LiveGift b) =>
      (a.sender?.id ?? a.senderName) == (b.sender?.id ?? b.senderName) &&
      a.recipientName == b.recipientName &&
      a.nameEn == b.nameEn &&
      a.emoji == b.emoji;

  void _showEffect(ChatMessage message) =>
      _celebrate((gift: null, effect: message, chain: 1));

  /// One at a time and each in full: a second gift never cuts off the first, so
  /// everyone in the room sees the same animations.
  void _celebrate(_Celebration next) {
    final settings = RoomEffectSettings.instance;
    if (!mounted || (!settings.gifts && !settings.banners)) return;
    if (_giftTimer?.isActive ?? false) {
      if (_celebrations.length >= 20) _celebrations.removeAt(0);
      _celebrations.add(next);
      return;
    }
    setState(() {
      _liveGift = next.gift;
      _liveEffect = next.effect;
      _chain = next.chain;
    });
    // A clip says when it is over; the timer only catches one that got stuck.
    final clip = VideoGift.parse(next.gift?.animation) != null;
    _giftTimer = Timer(
      _giftDuration(next.gift) + (clip ? VideoGift.slack : Duration.zero),
      _celebrationEnded,
    );
  }

  void _celebrationEnded() {
    _giftTimer?.cancel();
    if (!mounted) return;
    if (_celebrations.isNotEmpty) {
      _celebrate(_celebrations.removeAt(0));
      return;
    }
    setState(() {
      _liveGift = null;
      _liveEffect = null;
    });
  }

  Future<void> _openSeatReaction() async {
    if (!_room.seats.any((seat) => seat.user?.isMe == true)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).roomReactionTakeSeat),
        ),
      );
      return;
    }
    _dismissChatFocus();
    final emoji = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) =>
          SeatReactionPicker(onSelected: (value) => Navigator.pop(ctx, value)),
    );
    if (emoji == null || !mounted || _rooms == null) return;
    try {
      final room = await _rooms!.react(_room.id, emoji);
      if (mounted) setState(() => _room = room);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    }
  }

  Future<void> _sendRoomEffect(String effect) async {
    if (!mounted) return;
    try {
      final message = _rooms == null
          ? ChatMessage(
              sender: MockRepository.me,
              text: '',
              effectId: effect,
              effectEmoji: {
                'confetti': '🎉',
                'hearts': '💖',
                'stars': '✨',
                'fireworks': '🎆',
                'aurora': '🌌',
                'bubbles': '🫧',
                'comets': '☄️',
                'spotlight': '🔦',
                'petals': '🌸',
              }[effect],
              isSystem: true,
            )
          : await _rooms!.sendEffect(_room.id, effect);
      if (!mounted) return;
      if (message.id.isEmpty ||
          !_messages.any((item) => item.id == message.id)) {
        setState(() => _messages = [..._messages, message]);
      }
      _scrollToNewest();
      _showEffect(message);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    }
  }

  Future<void> _loadReward() async {
    try {
      final reward = await _rooms!.rewardStatus(_room.id);
      if (!mounted) return;
      setState(() => _reward = reward);
      _rewardTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } catch (_) {}
  }

  Future<void> _claimReward() async {
    if (_rooms == null || _reward?.available != true) return;
    try {
      final reward = await _rooms!.claimReward(_room.id);
      if (!mounted) return;
      setState(() {
        _reward = reward;
        if (reward.reward > 0 &&
            gameMotionDuration(context, 1000) != Duration.zero) {
          _rewardBurstAmount = reward.reward;
          _rewardBurstSequence++;
        }
        final balance = reward.balance;
        if (balance != null) {
          WalletRepository.publishBalance(
            AuthScope.of(context).publicId,
            balance,
          );
          _room = _room.copyWith(
            members: _room.members
                .map((user) => user.isMe ? user.copyWith(coins: balance) : user)
                .toList(growable: false),
            seats: _room.seats
                .map(
                  (seat) => seat.user?.isMe == true
                      ? seat.copyWith(user: seat.user!.copyWith(coins: balance))
                      : seat,
                )
                .toList(growable: false),
          );
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).roomRewardClaimed(reward.reward),
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> _openGifts({String? recipientId}) async {
    _dismissChatFocus();
    if (_rooms == null) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => _GiftSheet(
          gifts: const [],
          recipients: _room.members,
          balance: 0,
          onSend: (_, _) async {},
          onEffect: (effect) async {
            Navigator.pop(ctx);
            await _sendRoomEffect(effect);
          },
        ),
      );
      return;
    }
    await _joined.future;
    if (!mounted) return;
    final auth = AuthScope.of(context);
    final recipients = _room.members.toList();
    final List<GiftItem> gifts;
    final CoinWalletData wallet;
    try {
      final results = await Future.wait<Object>([
        GiftRepository(auth.api).gifts(),
        WalletRepository(auth.api).wallet(),
      ]);
      gifts = results[0] as List<GiftItem>;
      wallet = results[1] as CoinWalletData;
      WalletRepository.publishBalance(auth.publicId, wallet.balance);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _GiftSheet(
        gifts: gifts,
        onEffect: (effect) async {
          Navigator.pop(sheetContext);
          await _sendRoomEffect(effect);
        },
        balance: wallet.balance,
        recipients: recipients,
        initialRecipientId: recipientId,
        onSend: (gift, recipient) async {
          final result = await GiftRepository(
            auth.api,
            currentUserId: auth.publicId,
          ).send(_room.id, gift.id, recipient.id);
          WalletRepository.publishBalance(auth.publicId, result.senderBalance);
          if (sheetContext.mounted) Navigator.pop(sheetContext);
          if (mounted) {
            setState(() {
              AppUser updated(AppUser user) => user.id == auth.publicId
                  ? user.copyWith(coins: result.senderBalance)
                  : user.id == recipient.id
                  ? user.copyWith(coins: result.recipientBalance)
                  : user;
              _room = _room.copyWith(
                members: _room.members.map(updated).toList(growable: false),
                seats: _room.seats
                    .map(
                      (seat) => seat.user == null
                          ? seat
                          : seat.copyWith(user: updated(seat.user!)),
                    )
                    .toList(growable: false),
              );
              if (result.roomMessage != null &&
                  !_messages.any(
                    (message) => message.id == result.roomMessage!.id,
                  )) {
                _messages = [..._messages, result.roomMessage!];
              }
            });
            _scrollToNewest();
            if (result.roomMessage case final message?) {
              _receiveGift(message);
            } else {
              _showGift(
                LiveGift(
                  emoji: gift.emoji,
                  nameEn: gift.name,
                  nameAr: gift.name,
                  senderName: auth.name ?? '',
                  recipientName: recipient.name,
                  animation: gift.animation,
                ),
              );
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context).giftSent(recipient.name),
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _inviteFriends() async {
    final auth = AuthScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (_) => RoomInviteSheet(
        room: _room,
        api: auth.api,
        currentUserId: auth.publicId,
      ),
    );
  }

  Future<RoomMusicSnapshot> _youtubeSnapshot() {
    final auth = AuthScope.of(context);
    return RoomMusicRepository(
      auth.api,
      currentUserId: auth.publicId,
    ).snapshot(_room.id);
  }

  Future<RoomMusic?> _youtubeCommand(
    String action,
    int positionMs,
    int revision,
  ) async {
    if (!_canManageMusic) return _room.music;
    final auth = AuthScope.of(context);
    try {
      final updated =
          await RoomMusicRepository(
            auth.api,
            currentUserId: auth.publicId,
          ).control(
            _room.id,
            action,
            positionMs: positionMs,
            expectedRevision: revision,
          );
      if (mounted && updated.stateVersion >= _room.stateVersion) {
        setState(() => _room = updated);
      }
      return updated.music;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).roomMusicUnavailable),
          ),
        );
      }
      rethrow;
    }
  }

  Future<void> _openMusic() async {
    final rooms = _rooms;
    final auth = AuthScope.maybeOf(context);
    if (rooms == null || auth?.token == null) return;
    _dismissChatFocus();
    setState(() => _musicSheetOpen = true);
    await showModalBottomSheet<void>(
      context: context,
      requestFocus: false,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.of(context).bgElevated,
      builder: (_) => RoomMusicSheet(
        room: _room,
        repository: RoomMusicRepository(
          auth!.api,
          currentUserId: auth.publicId,
        ),
        roomRepository: rooms,
        isHost: _canManageMusic,
        onPickingAudioChanged: (value) => _pickingRoomAudio = value,
        onChanged: (room) {
          if (mounted) setState(() => _room = room);
        },
      ),
    );
    if (mounted) {
      _dismissChatFocus();
      setState(() => _musicSheetOpen = false);
    }
  }

  Future<void> _refreshActiveGames() async {
    if (_activeGamesRefreshing || _leaving || _rooms == null || !mounted) {
      return;
    }
    _activeGamesRefreshing = true;
    try {
      final repo = RoomActiveGamesRepository(AuthScope.of(context).api);
      final games = await repo.list(_room.id);
      if (mounted) setState(() => _activeGames = games);
    } catch (_) {
      // Keep the last confirmed game state across transient network failures.
    } finally {
      _activeGamesRefreshing = false;
    }
  }

  Future<void> _joinActiveGame(RoomActiveGame game) async {
    if (_joiningGame != null || !mounted) return;
    setState(() => _joiningGame = game.game);
    try {
      await RoomActiveGamesRepository(AuthScope.of(context).api).join(game);
      if (mounted) await _openActiveGame(game, joined: true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).roomGameJoinFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _joiningGame = null);
      unawaited(_refreshActiveGames());
    }
  }

  Future<void> _openActiveGame(
    RoomActiveGame game, {
    bool joined = false,
  }) async {
    if (!mounted) return;
    final spectator = !joined && !game.isPlayer;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/games/${game.game}'),
        builder: (_) => _gameScreen(game.game, spectatorOnly: spectator),
      ),
    );
    unawaited(_refreshActiveGames());
  }

  Future<void> _openGames() async {
    await _refreshActiveGames();
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final selection = await showModalBottomSheet<Object>(
      context: context,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_activeGames.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l.roomActiveGamesTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                RoomActiveGames(
                  games: _activeGames,
                  busyGame: _joiningGame,
                  onJoin: (game) => Navigator.pop(context, game),
                  onOpen: (game) => Navigator.pop(context, game),
                ),
                const Divider(height: 24),
              ],
              if (!_isHost && !_isModerator)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l.roomGamesManagersOnly,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (_isHost || _isModerator) ...[
                ListTile(
                  leading: const Text('🕵️', style: TextStyle(fontSize: 30)),
                  title: Text(l.spyTitle),
                  onTap: () => Navigator.pop(context, 'spy'),
                ),
                ListTile(
                  leading: const Text('🎭', style: TextStyle(fontSize: 30)),
                  title: Text(l.truthDareTitle),
                  onTap: () => Navigator.pop(context, 'truth'),
                ),
                ListTile(
                  leading: const Text('🎱', style: TextStyle(fontSize: 30)),
                  title: Text(l.poolTitle),
                  onTap: () => Navigator.pop(context, 'pool'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.casino_rounded,
                    size: 30,
                    color: AppColors.gold,
                  ),
                  title: Text(l.ludoTitle),
                  onTap: () => Navigator.pop(context, 'ludo'),
                ),
                ListTile(
                  leading: const Icon(Icons.style, color: AppColors.danger),
                  title: Text(l.cardsTitle),
                  onTap: () => Navigator.pop(context, 'cards'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (!mounted || selection == null) return;
    if (selection is RoomActiveGame) {
      if (selection.canJoin) {
        await _joinActiveGame(selection);
      } else {
        await _openActiveGame(selection);
      }
      return;
    }
    if (selection is! String) return;
    if (!_isHost && !_isModerator) return;
    final game = selection;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/games/$game'),
        builder: (_) => _gameScreen(game),
      ),
    );
  }

  Widget _gameScreen(String game, {bool spectatorOnly = false}) =>
      switch (game) {
        'pool' => RoomPoolScreen(room: _room, spectatorOnly: spectatorOnly),
        'ludo' => LudoScreen(room: _room, spectatorOnly: spectatorOnly),
        'cards' => ColorClashScreen(room: _room, spectatorOnly: spectatorOnly),
        'spy' => SpyGameScreen(room: _room, spectatorOnly: spectatorOnly),
        _ => TruthOrDareScreen(room: _room, spectatorOnly: spectatorOnly),
      };

  bool get _canManageMusic => _isHost || _isModerator;

  bool get _isHost => _room.members.any((user) => user.isMe && user.isHost);
  bool get _isModerator =>
      _room.members.any((user) => user.isMe && user.isModerator);

  Future<void> _checkGameRequests() async {
    if (!_isHost || _gameRequestDialogOpen || !mounted) return;
    try {
      final repo = GameRequestRepository(AuthScope.of(context).api);
      final request = await repo.pending(_room.id);
      if (request == null || !mounted) return;
      _gameRequestDialogOpen = true;
      final l = AppLocalizations.of(context);
      final gameName = switch (request.game) {
        'spy' => l.spyTitle,
        'pool' => l.poolTitle,
        'ludo' => l.ludoTitle,
        'cards' => l.cardsTitle,
        _ => l.truthDareTitle,
      };
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.gameRequestTitle),
          content: Text(l.gameRequestBody(request.requesterName, gameName)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l.gameRequestDecline),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l.gameRequestAccept),
            ),
          ],
        ),
      );
      if (accepted != null) {
        await repo.respond(request.id, accepted);
        if (accepted && mounted) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: RouteSettings(name: '/games/${request.game}'),
              builder: (_) => _gameScreen(request.game),
            ),
          );
        }
      }
    } catch (_) {
    } finally {
      _gameRequestDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: RoomEffectSettings.instance,
    builder: (context, _) => _buildRoom(context, _room),
  );

  Widget _buildRoom(BuildContext context, Room room) {
    final keyboardOpen =
        MediaQuery.viewInsetsOf(context).bottom > 0 && _chatFocusNode.hasFocus;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _entered) unawaited(_showExitChoices());
      },
      child: _rooms != null && !_entered
          ? const Scaffold(
              body: Center(child: Icon(Icons.meeting_room_outlined, size: 40)),
            )
          : Scaffold(
              resizeToAvoidBottomInset: true,
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppPalette.of(context).light
                          ? AppColors.lightSurfaceAlt
                          : const Color(0xFF3E334B),
                      AppPalette.of(context).light
                          ? AppColors.lightSurfaceHigh
                          : const Color(0xFF141A26),
                      AppPalette.of(context).bg,
                    ],
                    stops: [0, 0.45, 1],
                  ),
                ),
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Reserve space for the control bar; keep the chat usable on
                      // shorter screens and leave a visible part of the room above it.
                      final controlHeight = _controlBarHeight ?? 62.0;
                      final usableHeight =
                          (constraints.maxHeight - controlHeight).clamp(
                            0.0,
                            double.infinity,
                          );
                      final minChatHeight = usableHeight.clamp(0.0, 116.0);
                      // Keep space for the seats even when chat is expanded.
                      final stageFloor =
                          roomSeatRows(room.seats.length, type: room.roomType) *
                              (room.roomType == 'normal' ? 78.0 : 60.0) +
                          (room.roomType == 'cinema'
                              ? 260
                              : room.roomType == 'wedding' ||
                                    room.roomType == 'courtroom'
                              ? 72
                              : 0) +
                          12.0;
                      final maxChatHeight = (usableHeight - stageFloor).clamp(
                        minChatHeight,
                        usableHeight,
                      );
                      final stageHeight =
                          _stageContentHeight ?? stageFloor + 110;
                      final chatHeight = keyboardOpen
                          ? usableHeight
                          : _chatExpanded
                          ? maxChatHeight
                          // Half the screen for the stage, half for the chat
                          // and controls, unless the seats need more.
                          : math
                                .min(
                                  constraints.maxHeight / 2 - controlHeight,
                                  usableHeight - stageHeight,
                                )
                                .clamp(minChatHeight, maxChatHeight);
                      final seatExtra = keyboardOpen || _chatExpanded
                          ? 0.0
                          : math.max(
                              0.0,
                              usableHeight - chatHeight - stageHeight,
                            );
                      _measureRoomLayout(seatExtra);
                      return RoomMotion(
                        child: Stack(
                          children: [
                            if (room.backgroundUrl != null)
                              Positioned.fill(
                                child: BlurredNetworkImage(
                                  url: room.backgroundUrl!,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            if (room.backgroundUrl == null &&
                                room.roomType == 'normal')
                              Positioned.fill(
                                child: Image.asset(
                                  roomBackgroundPresets.first,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: RoomGlow(scene: room.roomType),
                              ),
                            ),
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AppPalette.of(context).light
                                          ? Colors.white.withValues(alpha: .18)
                                          : Colors.black.withValues(alpha: .34),
                                      AppPalette.of(context).light
                                          ? Colors.white.withValues(alpha: .28)
                                          : Colors.black.withValues(alpha: .48),
                                      AppPalette.of(context).bg.withValues(
                                        alpha: AppPalette.of(context).light
                                            ? .52
                                            : .76,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (room.backgroundUrl == null &&
                                room.roomType != 'normal')
                              Positioned.fill(
                                child: RoomThemeBackdrop(type: room.roomType),
                              ),
                            Column(
                              children: [
                                Expanded(
                                  child: Offstage(
                                    offstage: keyboardOpen,
                                    child: SingleChildScrollView(
                                      key: const PageStorageKey(
                                        'room-stage-scroll',
                                      ),
                                      controller: _stageScrollController,
                                      reverse: true,
                                      child: Column(
                                        key: _stageContentKey,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _RoomHeader(
                                            key: const ValueKey('room-header'),
                                            room: room,
                                            liked: _liked,
                                            canLike: !_isHost,
                                            onMore: _moreMenu,
                                            onLike: () =>
                                                unawaited(_toggleFavorite()),
                                            onInvite: _inviteFriends,
                                            onInfo: _showGroupInfo,
                                            onCopyId: _copyRoomId,
                                            onLeave: _showExitChoices,
                                          ),
                                          const SizedBox(height: 6),
                                          _RoomMetaPills(
                                            room: room,
                                            onLevel: () => showRoomLevelSheet(
                                              context,
                                              room.level!,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          if (room.roomType != 'normal')
                                            SizedBox(height: seatExtra / 2),
                                          if (room.roomType == 'cinema')
                                            RoomCinemaScreen(
                                              onChoose: _canManageMusic
                                                  ? _openMusic
                                                  : null,
                                              player:
                                                  room.music?.source ==
                                                      'youtube'
                                                  ? RoomMusicPlayer(
                                                      key: ValueKey(
                                                        'room-music-${room.music!.identity}',
                                                      ),
                                                      music: room.music!,
                                                      visible:
                                                          !keyboardOpen &&
                                                          !_musicSheetOpen,
                                                      inlineYoutube: true,
                                                      refreshYoutube:
                                                          _rooms == null
                                                          ? null
                                                          : _youtubeSnapshot,
                                                      onYoutubeCommand:
                                                          _canManageMusic &&
                                                              _rooms != null
                                                          ? _youtubeCommand
                                                          : null,
                                                    )
                                                  : null,
                                            ),
                                          if (room.roomType == 'courtroom')
                                            RoomCourtroomStage(
                                              room: room,
                                              onSeatTap: _seatAction,
                                              onSeatHold: (seat) => _seatAction(
                                                seat,
                                                manage: true,
                                              ),
                                              onUserTap: _showMemberActions,
                                              onManage: _isHost || _isModerator
                                                  ? _courtroomRoles
                                                  : null,
                                              audience: _SeatGrid(
                                                seats: room.seats
                                                    .skip(courtroomRoles.length)
                                                    .toList(),
                                                roomType: 'courtroom',
                                                micOn: _micOn,
                                                onSeatTap: _seatAction,
                                                onSeatHold: (seat) =>
                                                    _seatAction(
                                                      seat,
                                                      manage: true,
                                                    ),
                                                onUserTap: _showMemberActions,
                                              ),
                                            )
                                          else if (room.roomType == 'wedding')
                                            RoomWeddingStage(
                                              room: room,
                                              onSeatTap: _seatAction,
                                              onSeatHold: (seat) => _seatAction(
                                                seat,
                                                manage: true,
                                              ),
                                              onUserTap: _showMemberActions,
                                              onManage: _isHost || _isModerator
                                                  ? _weddingRoles
                                                  : null,
                                              guests: _SeatGrid(
                                                seats: room.seats
                                                    .skip(2)
                                                    .toList(),
                                                roomType: 'wedding',
                                                micOn: _micOn,
                                                onSeatTap: _seatAction,
                                                onSeatHold: (seat) =>
                                                    _seatAction(
                                                      seat,
                                                      manage: true,
                                                    ),
                                                onUserTap: _showMemberActions,
                                              ),
                                            )
                                          else
                                            _SeatGrid(
                                              seats: room.seats,
                                              roomType: room.roomType,
                                              extraHeight:
                                                  room.roomType == 'normal'
                                                  ? seatExtra
                                                  : 0,
                                              micOn: _micOn,
                                              onSeatTap: _seatAction,
                                              onSeatHold: (seat) => _seatAction(
                                                seat,
                                                manage: true,
                                              ),
                                              onUserTap: _showMemberActions,
                                            ),
                                          if (room.roomType != 'normal')
                                            SizedBox(height: seatExtra / 2),
                                          const SizedBox(height: 8),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: RoomChallengeBar(
                                              key: _challengeKey,
                                              room: room,
                                              canManage:
                                                  _isHost || _isModerator,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  height: chatHeight,
                                  child: _ChatPanel(
                                    messages: _messages,
                                    participants: room.members,
                                    // Like the strip beside it: people here
                                    // who are not on a seat.
                                    audienceCount: room.members
                                        .where(
                                          (member) => !room.seats.any(
                                            (seat) =>
                                                seat.user?.id == member.id,
                                          ),
                                        )
                                        .length,
                                    scrollController: _scrollController,
                                    onDismissKeyboard: _dismissChatFocus,
                                    onProfile: _showMemberActions,
                                    onMembers: _showGroupInfo,
                                    audience: _WaitingParticipants(
                                      room: room,
                                      onProfile: _showMemberActions,
                                      onManage:
                                          _isHost ||
                                              _isModerator ||
                                              _isSeatedJudge
                                          ? _waitingAction
                                          : null,
                                    ),
                                    reward: keyboardOpen
                                        ? null
                                        : _TreasureChest(
                                            status: _reward,
                                            onTap: _claimReward,
                                          ),
                                    expanded: _chatExpanded,
                                    onToggleExpand: keyboardOpen
                                        ? null
                                        : () {
                                            _pinStageToChat();
                                            setState(() {
                                              _chatExpanded = !_chatExpanded;
                                            });
                                          },
                                  ),
                                ),
                                if (room.music?.source == 'library')
                                  RoomMusicPlayer(
                                    key: ValueKey(
                                      'room-music-${room.music!.identity}',
                                    ),
                                    music: room.music!,
                                    visible: false,
                                    audioEnabled:
                                        RoomEffectSettings.instance.music &&
                                        !roomBubbleRouteObserver.isGameVisible,
                                  ),
                                KeyedSubtree(
                                  key: _controlBarKey,
                                  child: RoomBottomBar(
                                    seated: room.seats.any(
                                      (seat) => seat.user?.isMe == true,
                                    ),
                                    typing: keyboardOpen,
                                    controller: _chatController,
                                    focusNode: _chatFocusNode,
                                    onSend: () => unawaited(_send()),
                                    micOn: _micOn,
                                    micLocked: room.members.any(
                                      (member) =>
                                          member.isMe && member.micLocked,
                                    ),
                                    onToggleMic: _toggleMic,
                                    onReaction: _openSeatReaction,
                                    onMessages: _showMessages,
                                    onGift: () => unawaited(_openGifts()),
                                    onTools: _openTools,
                                  ),
                                ),
                              ],
                            ),
                            if (room.roomType != 'cinema' &&
                                room.music?.source == 'youtube' &&
                                _dismissedYoutubeId != room.music!.identity)
                              PositionedDirectional(
                                start: _youtubeOffset.dx.clamp(
                                  0.0,
                                  (constraints.maxWidth -
                                          RoomYoutubeDock.playerWidth)
                                      .clamp(0.0, double.infinity),
                                ),
                                top: _youtubeOffset.dy.clamp(
                                  0.0,
                                  (constraints.maxHeight -
                                          RoomYoutubeDock.totalHeight)
                                      .clamp(0.0, double.infinity),
                                ),
                                child: RoomMusicPlayer(
                                  key: ValueKey(
                                    'room-music-${room.music!.identity}',
                                  ),
                                  music: room.music!,
                                  visible: !keyboardOpen && !_musicSheetOpen,
                                  refreshYoutube: _rooms == null
                                      ? null
                                      : _youtubeSnapshot,
                                  onYoutubeCommand:
                                      _canManageMusic && _rooms != null
                                      ? _youtubeCommand
                                      : null,
                                  onDismiss: () {
                                    _dismissChatFocus();
                                    setState(
                                      () => _dismissedYoutubeId =
                                          room.music!.identity,
                                    );
                                  },
                                  onDrag: (details) => setState(() {
                                    final delta = details.delta;
                                    final direction = Directionality.of(
                                      context,
                                    );
                                    _youtubeOffset = Offset(
                                      (_youtubeOffset.dx +
                                              (direction == TextDirection.rtl
                                                  ? -delta.dx
                                                  : delta.dx))
                                          .clamp(
                                            0.0,
                                            (constraints.maxWidth -
                                                    RoomYoutubeDock.playerWidth)
                                                .clamp(0.0, double.infinity),
                                          ),
                                      (_youtubeOffset.dy + delta.dy).clamp(
                                        0.0,
                                        (constraints.maxHeight -
                                                RoomYoutubeDock.totalHeight)
                                            .clamp(0.0, double.infinity),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            if (room.roomType != 'cinema' &&
                                room.music?.source == 'youtube' &&
                                !keyboardOpen &&
                                !_musicSheetOpen &&
                                _dismissedYoutubeId == room.music!.identity)
                              PositionedDirectional(
                                end: 12,
                                top: 72,
                                child: IconButton.filledTonal(
                                  key: const ValueKey(
                                    'room-music-youtube-restore',
                                  ),
                                  icon: const Icon(
                                    Icons.ondemand_video_rounded,
                                  ),
                                  tooltip: AppLocalizations.of(context)
                                      .roomMusicReopenPlayer,
                                  onPressed: () => setState(
                                    () => _dismissedYoutubeId = null,
                                  ),
                                ),
                              ),
                            Positioned(
                              key: const ValueKey('room-arrivals'),
                              left: 8,
                              right: 8,
                              top: 50,
                              child: RoomArrivals(
                                members: room.members,
                                showSelf: _showMyEntrance,
                                enabled: RoomEffectSettings.instance.entrances,
                                visible:
                                    _entered &&
                                    !_leaving &&
                                    !keyboardOpen &&
                                    _liveGift == null &&
                                    _liveEffect == null &&
                                    _rewardBurstAmount == 0,
                              ),
                            ),
                            if (_rewardBurstAmount > 0)
                              Positioned.fill(
                                child: RoomRewardBurst(
                                  key: ValueKey(
                                    'reward-burst-$_rewardBurstSequence',
                                  ),
                                  amount: _rewardBurstAmount,
                                  onComplete: () {
                                    if (mounted) {
                                      setState(() => _rewardBurstAmount = 0);
                                    }
                                  },
                                ),
                              ),
                            if (_liveGift != null || _liveEffect != null)
                              Positioned.fill(
                                child: _GiftCelebration(
                                  key: ValueKey(_liveGift ?? _liveEffect),
                                  gift: _liveGift,
                                  chain: _chain,
                                  effect: _liveEffect,
                                  onClipEnd: _celebrationEnded,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
    );
  }
}

// ---------------------------------------------------------------- header

class _ExitChoice extends StatelessWidget {
  const _ExitChoice({
    super.key,
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppPalette.of(context).surfaceHigh,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppPalette.of(context).surface,
              child: Icon(
                icon,
                color: AppPalette.of(context).textPrimary,
                size: 28,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppPalette.of(context).textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RoomHeader extends StatelessWidget {
  const _RoomHeader({
    super.key,
    required this.room,
    required this.liked,
    required this.canLike,
    required this.onMore,
    required this.onLike,
    required this.onInvite,
    required this.onInfo,
    required this.onCopyId,
    required this.onLeave,
  });

  final Room room;
  final bool liked;
  final bool canLike;
  final VoidCallback onMore;
  final VoidCallback onLike;
  final VoidCallback onInvite;
  final VoidCallback onInfo;
  final VoidCallback onCopyId;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final idLabel = l.roomIdLabel(room.numericId);
    final glass = Colors.black.withValues(alpha: .28);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      child: Row(
        children: [
          CircleIconButton(
            icon: Icons.keyboard_arrow_down_rounded,
            background: glass,
            size: 36,
            iconSize: 22,
            onTap: onLeave,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Material(
                color: glass,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onInfo,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 40,
                        child: room.imageUrl == null
                            ? const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.levelPink,
                                    ],
                                  ),
                                ),
                                child: Icon(
                                  Icons.graphic_eq_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              )
                            : BlurredNetworkImage(
                                url: room.imageUrl!,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 8,
                            end: 10,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                room.name,
                                textDirection: directionOf(room.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: kFontFamily,
                                  fontFamilyFallback: kFontFallback,
                                  fontSize: 13,
                                  height: 1.3,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              InkWell(
                                key: const ValueKey('room-id-copy'),
                                onTap: onCopyId,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        idLabel,
                                        textDirection: directionOf(idLabel),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          height: 1.4,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.copy_rounded,
                                      size: 11,
                                      color: Colors.white70,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (canLike)
            RoomLikeButton(
              liked: liked,
              onPressed: onLike,
              size: 34,
              backgroundColor: glass,
            ),
          const SizedBox(width: 6),
          Tooltip(
            message: l.roomInviteTitle,
            child: CircleIconButton(
              icon: Icons.person_add_alt_1_rounded,
              background: glass,
              size: 34,
              onTap: onInvite,
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: l.roomControlMore,
            child: CircleIconButton(
              icon: Icons.more_horiz_rounded,
              background: glass,
              size: 34,
              onTap: onMore,
            ),
          ),
        ],
      ),
    );
  }
}

Duration _giftDuration(LiveGift? gift) =>
    VideoGift.parse(gift?.animation)?.duration ?? const Duration(seconds: 4);

class _GiftCelebration extends StatefulWidget {
  const _GiftCelebration({
    super.key,
    this.gift,
    this.effect,
    required this.chain,
    required this.onClipEnd,
  });
  final int chain;
  final VoidCallback onClipEnd;
  final LiveGift? gift;
  final ChatMessage? effect;

  @override
  State<_GiftCelebration> createState() => _GiftCelebrationState();
}

class _GiftCelebrationState extends State<_GiftCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _giftDuration(widget.gift),
  )..forward();

  @override
  void initState() {
    super.initState();
    final video = VideoGift.parse(widget.gift?.animation);
    if (video == null) return;
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onClipEnd();
    });
    final settings = RoomEffectSettings.instance;
    final app = WidgetsBinding.instance.lifecycleState;
    if (settings.gifts &&
        settings.sounds &&
        !roomBubbleRouteObserver.isGameVisible &&
        (app == null || app == AppLifecycleState.resumed)) {
      _sound = RoomGiftSound(video);
      unawaited(_sound!.start());
    }
    settings.addListener(_silence);
  }

  RoomGiftSound? _sound;

  /// Someone who turns the sound off means now, not from the next gift on.
  void _silence() {
    final settings = RoomEffectSettings.instance;
    if (!settings.gifts || !settings.sounds) _sound?.stop();
  }

  void _hold(bool waiting) {
    waiting ? _controller.stop() : _controller.forward();
    _sound?.hold(waiting);
  }

  static const _particles = <(double, double, double)>[
    (-.88, -.72, 30),
    (-.55, -.88, 42),
    (-.18, -.70, 28),
    (.25, -.90, 38),
    (.68, -.68, 32),
    (.90, -.35, 44),
    (-.92, -.20, 40),
    (-.65, .12, 28),
    (.72, .08, 36),
    (.92, .30, 30),
    (-.85, .50, 34),
    (-.42, .72, 42),
    (.02, .82, 30),
    (.48, .68, 40),
    (.82, .55, 28),
    (-.76, -.47, 34),
    (-.38, -.34, 42),
    (.08, -.52, 32),
    (.45, -.28, 40),
    (.78, -.08, 34),
    (-.74, .32, 30),
    (-.30, .45, 36),
    (.21, .25, 44),
    (.63, .42, 34),
    (.04, -.12, 38),
  ];

  @override
  void dispose() {
    RoomEffectSettings.instance.removeListener(_silence);
    _sound?.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = RoomEffectSettings.instance;
    final gift = widget.gift;
    final effect = widget.effect;
    final animal = AnimalGift.parse(gift?.animation);
    final video = VideoGift.parse(gift?.animation);
    final emoji = effect?.effectEmoji ?? gift?.emoji ?? '✨';
    final detail = effect != null
        ? '${l.roomBannerEffect} $emoji'
        : l.roomBannerGift(
            gift!.name(Localizations.localeOf(context).languageCode),
            gift.recipientName,
          );
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _controller.value;
          // A clip ends on its best moment, so it leaves later and faster.
          final leave = video == null ? .78 : .92;
          final fade = progress < leave ? 1.0 : (1 - progress) / (1 - leave);
          final entrance = Curves.elasticOut.transform(
            (progress / .32).clamp(0.0, 1.0),
          );
          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Stack(
              children: [
                if (settings.gifts) ...[
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .28),
                    ),
                  ),
                  if (animal != null)
                    Positioned.fill(
                      child: AnimalEffect(
                        key: ValueKey('room-${animal.name}-animation'),
                        animal: animal,
                        progress: progress,
                      ),
                    ),
                  if (video != null)
                    Positioned.fill(
                      child: VideoGiftEffect(
                        key: ValueKey('room-${video.name}-animation'),
                        gift: video,
                        progress: progress,
                        onWaiting: _hold,
                      ),
                    ),
                  if (effect != null &&
                      const {
                        'fireworks',
                        'aurora',
                        'bubbles',
                        'comets',
                        'spotlight',
                        'petals',
                      }.contains(effect.effectId))
                    Positioned.fill(
                      child: CustomPaint(
                        painter: RoomEffectPainter(effect.effectId!, progress),
                      ),
                    ),
                  if (animal == null &&
                      video == null &&
                      (effect == null ||
                          !const {
                            'fireworks',
                            'aurora',
                            'bubbles',
                            'comets',
                            'spotlight',
                            'petals',
                          }.contains(effect.effectId)))
                    for (var i = 0; i < _particles.length; i++)
                      Align(
                        alignment: Alignment(
                          _particles[i].$1,
                          _particles[i].$2 - progress * .18,
                        ),
                        child: Transform.scale(
                          scale: Curves.easeOutBack.transform(
                            ((progress - i * .018) / .30).clamp(0.0, 1.0),
                          ),
                          child: Text(
                            emoji,
                            style: TextStyle(fontSize: _particles[i].$3),
                          ),
                        ),
                      ),
                  if (gift != null &&
                      widget.chain >= 5 &&
                      gameMotionDuration(context, 1) != Duration.zero)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: PrizeBurst(
                          (progress * 2).clamp(0.0, 1.0),
                          GiftCombos.tier(widget.chain),
                        ),
                      ),
                    ),
                  if (gift != null && animal == null && video == null)
                    Align(
                      alignment: const Alignment(0, -.05),
                      child: Transform.scale(
                        scale: entrance * (1 + .08 * (1 - progress)),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold.withValues(alpha: .16),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(
                                  alpha: .75 * fade,
                                ),
                                blurRadius: 60,
                                spreadRadius: 18,
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 100),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
                if (settings.banners)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 54, 16, 0),
                      child: RoomGiftBanner(
                        sender: effect?.sender ?? gift?.sender,
                        senderName:
                            effect?.sender?.name ?? gift?.senderName ?? '',
                        detail: detail,
                        emoji: emoji,
                        animation: gift?.animation,
                        chain: gift == null ? 1 : widget.chain,
                        progress: progress,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RoomMetaPills extends StatelessWidget {
  const _RoomMetaPills({required this.room, required this.onLevel});

  final Room room;
  final VoidCallback onLevel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (room.level case final level?) ...[
            RoomLevelPill(level: level, onTap: onLevel),
            const SizedBox(width: 8),
          ],
          CountPill(
            dense: true,
            // The tag is data, but the only value the mock produces is the
            // "chatting" state, so it is rendered from the catalogue for now.
            label: room.roomType == 'wedding'
                ? AppLocalizations.of(context).roomTypeWedding
                : room.roomType == 'cinema'
                ? AppLocalizations.of(context).roomTypeCinema
                : room.roomType == 'courtroom'
                ? AppLocalizations.of(context).roomTypeCourtroom
                : AppLocalizations.of(context).roomTagChatting,
            background: Colors.black.withValues(alpha: .28),
            foreground: AppPalette.of(context).textPrimary,
          ),
          const SizedBox(width: 8),
          CountPill(
            dense: true,
            label: room.language,
            icon: Icons.language_rounded,
            background: Colors.black.withValues(alpha: .28),
            foreground: AppColors.accent,
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- seat grid

class _WaitingParticipants extends StatelessWidget {
  const _WaitingParticipants({
    required this.room,
    required this.onProfile,
    this.onManage,
  });
  final Room room;
  final ValueChanged<AppUser> onProfile;
  final ValueChanged<AppUser>? onManage;

  @override
  Widget build(BuildContext context) {
    final seated = room.seats
        .map((seat) => seat.user?.id)
        .whereType<String>()
        .toSet();
    final waiting = room.members
        .where((user) => !seated.contains(user.id))
        .toList(growable: false);
    if (waiting.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: SizedBox(
        height: 30,
        child: SingleChildScrollView(
          key: const ValueKey('room-waiting-strip'),
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final user in waiting)
                Semantics(
                  label: user.name,
                  button: true,
                  child: GestureDetector(
                    key: ValueKey('room-waiting-${user.id}'),
                    onLongPress: user.isMe ? null : () => onManage?.call(user),
                    onTap: () => onProfile(user),
                    child: SizedBox(
                      width: 28,
                      child: Center(
                        child: AvatarCircle(
                          user: user,
                          size: 26,
                          ringColor: user.isHost
                              ? AppColors.warning
                              : user.isModerator
                              ? AppColors.accent
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeatGrid extends StatelessWidget {
  const _SeatGrid({
    required this.seats,
    required this.micOn,
    required this.onSeatTap,
    required this.onSeatHold,
    required this.onUserTap,
    this.roomType = 'normal',
    this.extraHeight = 0,
  });

  final List<Seat> seats;
  final bool micOn;
  final ValueChanged<Seat> onSeatTap;
  final ValueChanged<Seat> onSeatHold;
  final ValueChanged<AppUser> onUserTap;
  final String roomType;

  /// Spare height to fill: seats grow first, the rest goes around the rows.
  final double extraHeight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('room-seat-grid'),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = roomType == 'normal'
              ? roomSeatColumns(seats.length)
              : 4;
          final width = (constraints.maxWidth - (columns - 1) * 6) / columns;
          final rows = math.max(1, (seats.length / columns).ceil());
          final grow = math.max(
            0.0,
            math.min(extraHeight / rows, math.min(22.0, width - 58)),
          );
          final gap = (extraHeight - grow * rows) / (rows + 1);
          Widget row(int start, int end) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = start; i < end; i++) ...[
                if (i > start) const SizedBox(width: 6),
                SizedBox(
                  key: ValueKey('room-seat-${seats[i].index}'),
                  width: width,
                  height: (roomType == 'normal' ? 76 : 58) + grow,
                  child: SeatReactionOverlay(
                    reaction: seats[i].reaction,
                    child: AnimatedSwitcher(
                      duration: gameMotionDuration(context, 200),
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeOut,
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: _SeatTile(
                        key: ValueKey(
                          'occupant-${seats[i].index}-${seats[i].user?.id}-${seats[i].locked}',
                        ),
                        seat: seats[i],
                        size: 50 + grow,
                        compact: roomType != 'normal',
                        cinema: roomType == 'cinema',
                        wedding: roomType == 'wedding',
                        micOn: micOn,
                        onTap: () => onSeatTap(seats[i]),
                        onHold: () => onSeatHold(seats[i]),
                        onUserTap: onUserTap,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: gap),
              for (var start = 0; start < seats.length; start += columns) ...[
                if (start > 0) SizedBox(height: 2 + gap),
                row(start, (start + columns).clamp(0, seats.length)),
              ],
              SizedBox(height: gap),
            ],
          );
        },
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    super.key,
    required this.seat,
    required this.micOn,
    required this.onTap,
    required this.onHold,
    required this.onUserTap,
    this.size = 50,
    this.compact = false,
    this.cinema = false,
    this.wedding = false,
  });

  final Seat seat;
  final bool micOn;
  final VoidCallback onTap;
  final VoidCallback onHold;
  final ValueChanged<AppUser> onUserTap;
  final double size;
  final bool compact;
  final bool cinema;
  final bool wedding;

  @override
  Widget build(BuildContext context) {
    final user = seat.user;

    if (compact) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: onHold,
        onTap: user == null || user.isMe ? onTap : () => onUserTap(user),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (wedding)
                    WeddingArch(
                      size: 34,
                      user: user,
                      child: seat.reservedForName != null
                          ? const _ReservedMark(color: AppColors.gold)
                          : Icon(
                              seat.locked
                                  ? Icons.lock_rounded
                                  : Icons.add_rounded,
                              color: AppColors.gold,
                              size: 18,
                            ),
                    )
                  else if (user == null && seat.reservedForName != null)
                    const _ReservedMark(color: AppColors.gold)
                  else if (user == null)
                    Icon(
                      seat.locked
                          ? Icons.lock_rounded
                          : cinema
                          ? Icons.weekend_rounded
                          : Icons.person_add_alt_rounded,
                      color: cinema
                          ? AppColors.danger.withValues(alpha: .7)
                          : AppColors.gold.withValues(alpha: .6),
                      size: 27,
                    )
                  else
                    RoomGlow(
                      host: user.isHost,
                      muted: seat.micLocked || user.micLocked || user.micMuted,
                      child: AvatarCircle(user: user, size: 30),
                    ),
                  if (seat.micLocked || user?.micLocked == true)
                    const SeatMicrophoneBadge()
                  else if (user?.micMuted == true)
                    const PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: Icon(
                        Icons.mic_off_rounded,
                        size: 12,
                        color: AppColors.danger,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              user?.name ?? seat.reservedForName ?? '${seat.index}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                color: AppPalette.of(context).textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (user == null) {
      final l = AppLocalizations.of(context);
      final reservedFor = seat.reservedForName;
      return Semantics(
        button: true,
        label:
            '${seat.index} ${reservedFor != null
                ? l.roomSeatReservedFor(reservedFor)
                : seat.locked
                ? l.roomSeatLocked
                : l.roomSeatOpen}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onHold,
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: size,
                width: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .2),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (reservedFor != null)
                      const _ReservedMark(color: Colors.white)
                    else
                      Icon(
                        seat.locked ? Icons.lock_rounded : Icons.add_rounded,
                        color: Colors.white.withValues(alpha: .85),
                        size: seat.locked ? 20 : 26,
                      ),
                    if (seat.micLocked) const SeatMicrophoneBadge(),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                reservedFor ?? '${seat.index}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: .75),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // "You" reflects the live mic toggle; everyone else uses their mock state.
    final muted = user.isMe ? !micOn : user.micMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size + 2,
          height: size + 2,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onLongPress: onHold,
                onTap: user.isMe ? onTap : () => onUserTap(user),
                child: RoomGlow(
                  host: user.isHost,
                  muted: seat.micLocked || user.micLocked || muted,
                  child: AvatarCircle(
                    user: user,
                    size: size - 2,
                    ringColor: user.isHost
                        ? AppColors.danger
                        : AppColors.primary.withValues(alpha: 0.8),
                  ),
                ),
              ),
              if (user.isHost)
                const Positioned(
                  top: -5,
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    size: 15,
                    color: AppColors.gold,
                  ),
                ),
              if (seat.micLocked || user.micLocked)
                const SeatMicrophoneBadge()
              else if (muted)
                PositionedDirectional(
                  end: 2,
                  bottom: 2,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: AppPalette.of(context).surfaceHigh,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.mic_off_rounded,
                      size: 10,
                      color: AppPalette.of(context).textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        GestureDetector(
          onTap: () => onUserTap(user),
          child: Text(
            user.name,
            textDirection: directionOf(user.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: kFontFamily,
              fontFamilyFallback: kFontFallback,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppPalette.of(context).textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// A lock with "Reserved" under it, so the name keeps the line below the seat.
class _ReservedMark extends StatelessWidget {
  const _ReservedMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_rounded, color: color, size: 16),
          Text(
            AppLocalizations.of(context).roomSeatReserved,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    ),
  );
}

// ------------------------------------------------------------ chat panel

class _ChatPanel extends StatefulWidget {
  const _ChatPanel({
    required this.messages,
    required this.participants,
    required this.audienceCount,
    required this.audience,
    required this.onMembers,
    this.reward,
    required this.scrollController,
    required this.onProfile,
    required this.onDismissKeyboard,
    required this.expanded,
    required this.onToggleExpand,
  });

  final List<ChatMessage> messages;
  final List<AppUser> participants;
  final int audienceCount;
  final Widget audience;
  final VoidCallback onMembers;
  final Widget? reward;
  final ScrollController scrollController;
  final ValueChanged<AppUser> onProfile;
  final VoidCallback onDismissKeyboard;
  final bool expanded;
  final VoidCallback? onToggleExpand;

  @override
  State<_ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<_ChatPanel> {
  String _filter = 'all';
  // Messages already in the feed, so scrolling back to one does not fade it in
  // again as if it had just been sent.
  final _known = <Object>{};

  static Object _identity(ChatMessage message) =>
      message.id.isEmpty ? message : message.id;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _known.addAll(widget.messages.map(_identity));
    });
    final l = AppLocalizations.of(context);
    final people = <String, AppUser>{
      for (final message in widget.messages)
        if (message.sender != null) message.sender!.id: message.sender!,
      for (final user in widget.participants) user.id: user,
    };
    final myId = AuthScope.maybeOf(context)?.publicId;
    final messages = widget.messages
        .where(
          (message) => switch (_filter) {
            'all' => true,
            'me' =>
              message.sender != null &&
                  (message.sender!.isMe || message.sender!.id == myId),
            'gifts' => message.isGift,
            'system' => message.isSystem && !message.isGift,
            _ => message.sender?.id == _filter.substring(5),
          },
        )
        .toList(growable: false);
    return Container(
      key: const ValueKey('room-chat-panel'),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 4),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 30,
                constraints: const BoxConstraints(maxWidth: 190),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .28),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: RoomChatFilters(
                        people: people.values.toList(),
                        selected: _filter,
                        onSelected: (value) => setState(() => _filter = value),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('room-chat-expand-toggle'),
                      onPressed: widget.onToggleExpand,
                      tooltip: widget.expanded
                          ? l.roomChatCollapse
                          : l.roomChatExpand,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 38,
                        height: 30,
                      ),
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      iconSize: 16,
                      color: Colors.white,
                      icon: Icon(
                        widget.expanded
                            ? Icons.close_fullscreen_rounded
                            : Icons.open_in_full_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: widget.audience),
              const SizedBox(width: 6),
              GestureDetector(
                key: const ValueKey('room-audience-count'),
                onTap: widget.onMembers,
                child: CountPill(
                  label: '${widget.audienceCount}',
                  icon: Icons.person_outline_rounded,
                  background: Colors.black.withValues(alpha: .28),
                  foreground: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            // Reversed so the feed sits on the bottom edge and new messages
            // land next to the input, the way chat is expected to behave.
            child: GestureDetector(
              // A tap beside the messages puts the keyboard away. Dragging
              // still scrolls, and people in the list keep their own tap.
              behavior: HitTestBehavior.opaque,
              onTap: widget.onDismissKeyboard,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: messages.isEmpty
                        ? Center(
                            child: Text(
                              l.roomChatFilterEmpty,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppPalette.of(context).textSecondary,
                              ),
                            ),
                          )
                        : ListView.separated(
                            key: ValueKey('room-chat-history-$_filter'),
                            controller: widget.scrollController,
                            reverse: true,
                            padding: EdgeInsetsDirectional.only(
                              end: widget.reward == null ? 0 : 52,
                            ),
                            itemCount: messages.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) => _ChatRow(
                              key: messages[messages.length - 1 - i].id.isEmpty
                                  ? ObjectKey(messages[messages.length - 1 - i])
                                  : ValueKey(
                                      messages[messages.length - 1 - i].id,
                                    ),
                              message: messages[messages.length - 1 - i],
                              arriving: !_known.contains(
                                _identity(messages[messages.length - 1 - i]),
                              ),
                              onProfile: widget.onProfile,
                            ),
                          ),
                  ),
                  if (widget.reward != null)
                    PositionedDirectional(
                      end: 0,
                      bottom: 2,
                      child: widget.reward!,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({
    super.key,
    required this.message,
    required this.arriving,
    required this.onProfile,
  });

  final ChatMessage message;
  final bool arriving;
  final ValueChanged<AppUser> onProfile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sender = message.sender;
    final activity = message.activity;
    final name = activity?['actor_name']?.toString() ?? sender?.name ?? '';
    final roomName = activity?['room_name']?.toString() ?? '';
    final activityText = switch (activity?['event']) {
      'room_favorited' => l.roomActivityFavorite(name, roomName),
      'membership_requested' => l.roomActivityMembershipRequested(
        name,
        roomName,
      ),
      'membership_invited' => l.roomActivityMembershipInvited(
        name,
        activity?['target_name']?.toString() ?? '',
      ),
      'membership_accepted' => l.roomActivityMembershipAccepted(name, roomName),
      _ => null,
    };
    final text =
        activityText ??
        (message.isGift
            ? l.roomGiftAnnouncement(
                sender?.name ?? '',
                message.giftEmoji ?? '🎁',
                message.giftName(Localizations.localeOf(context).languageCode),
                message.giftRecipientName ?? '',
              )
            : message.isEffect
            ? l.roomEffectAnnouncement(
                sender?.name ?? '',
                message.effectEmoji ?? '✨',
              )
            : message.text);
    return GameArrival(
      play: arriving,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sender != null)
            GestureDetector(
              key: ValueKey('room-chat-avatar-${message.id}'),
              onTap: () => onProfile(sender),
              child: AvatarCircle(user: sender, size: 38),
            )
          else
            CircleAvatar(
              radius: 19,
              backgroundColor: Colors.white.withValues(alpha: .16),
              child: const Icon(
                Icons.campaign_rounded,
                size: 21,
                color: AppColors.accent,
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: sender == null ? null : () => onProfile(sender),
                  child: Text(
                    sender?.name ?? l.roomSystemSender,
                    textDirection: directionOf(
                      sender?.name ?? l.roomSystemSender,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kFontFamily,
                      fontFamilyFallback: kFontFallback,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.of(context).textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .34),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    text,
                    textDirection: directionOf(text),
                    style: TextStyle(
                      fontFamily: kFontFamily,
                      fontFamilyFallback: kFontFallback,
                      fontSize: 14.5,
                      height: 1.25,
                      color: AppPalette.of(context).textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GiftSheet extends StatefulWidget {
  const _GiftSheet({
    required this.gifts,
    required this.recipients,
    required this.balance,
    this.initialRecipientId,
    required this.onSend,
    required this.onEffect,
  });
  final Future<void> Function(String) onEffect;
  final List<GiftItem> gifts;
  final List<AppUser> recipients;
  final int balance;
  final String? initialRecipientId;
  final Future<void> Function(GiftItem, AppUser) onSend;
  @override
  State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  AppUser? recipient;
  bool busy = false;
  bool effects = false;

  @override
  void initState() {
    super.initState();
    recipient = widget.recipients
        .where((user) => user.id == widget.initialRecipientId)
        .firstOrNull;
    if (widget.recipients.length == 1) recipient ??= widget.recipients.first;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          key: const ValueKey('room-gift-sheet'),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.roomCelebrationsTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  CloseButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.card_giftcard),
                    label: Text(l.giftSendTitle),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(l.roomEffectsTitle),
                  ),
                ],
                selected: {effects},
                onSelectionChanged: busy
                    ? null
                    : (value) => setState(() => effects = value.first),
              ),
              const SizedBox(height: 8),
              if (effects)
                RoomEffectsGrid(onSelected: widget.onEffect)
              else ...[
                Container(
                  key: const ValueKey('gift-balance'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.surfaceHigh,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l.profileCoinBalance)),
                      Text(
                        '${widget.balance}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (widget.recipients.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(l.giftNoRecipients),
                  )
                else ...[
                  DropdownButtonFormField<AppUser>(
                    key: const ValueKey('gift-recipient'),
                    initialValue: recipient,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.giftRecipient),
                    items: widget.recipients
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(
                              u.isMe ? l.giftRecipientSelf : u.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: directionOf(u.name),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: busy
                        ? null
                        : (u) => setState(() => recipient = u),
                  ),
                  if (recipient?.isMe == true) ...[
                    const SizedBox(height: 10),
                    Text(
                      l.giftSelfChargeNotice,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: .9,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                    itemCount: widget.gifts.length,
                    itemBuilder: (_, i) {
                      final gift = widget.gifts[i];
                      return Material(
                        color: palette.surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          key: ValueKey('room-gift-${gift.id}'),
                          borderRadius: BorderRadius.circular(16),
                          onTap: busy || recipient == null
                              ? null
                              : () async {
                                  if (widget.balance < gift.price) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l.giftInsufficientGold),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() => busy = true);
                                  try {
                                    await widget.onSend(gift, recipient!);
                                  } on ApiException catch (error) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        this.context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            error.errorFor('balance') != null
                                                ? l.giftInsufficientGold
                                                : l.giftFailed,
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (_) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        this.context,
                                      ).showSnackBar(
                                        SnackBar(content: Text(l.giftFailed)),
                                      );
                                    }
                                  } finally {
                                    if (mounted) setState(() => busy = false);
                                  }
                                },
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (AnimalGift.parse(gift.animation)
                                    case final animal?)
                                  SizedBox.square(
                                    dimension: 44,
                                    child: AnimalEffect(
                                      animal: animal,
                                      progress: 0,
                                      thumbnail: true,
                                    ),
                                  )
                                else if (VideoGift.parse(gift.animation)
                                    case final video?)
                                  SizedBox.square(
                                    dimension: 44,
                                    child: VideoGiftIcon(gift: video),
                                  )
                                else
                                  Text(
                                    gift.emoji,
                                    style: const TextStyle(fontSize: 30),
                                  ),
                                const SizedBox(height: 5),
                                Text(
                                  gift.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  l.giftPrice(gift.price),
                                  style: TextStyle(
                                    color: widget.balance >= gift.price
                                        ? (palette.light
                                              ? palette.textPrimary
                                              : AppColors.gold)
                                        : palette.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- control bar

/// Timed reward chest. The countdown is cosmetic here —
/// SERVER: the real timer must be authoritative or it will be farmed.
class _TreasureChest extends StatelessWidget {
  const _TreasureChest({required this.status, required this.onTap});
  final RoomRewardStatus? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final remaining = status?.readyAt?.difference(DateTime.now());
    final available =
        status?.available == true ||
        (remaining != null && remaining.inSeconds <= 0);
    final seconds = remaining == null || remaining.inSeconds <= 0
        ? 0
        : remaining.inSeconds;
    final label = status == null
        ? '--:--'
        : available
        ? AppLocalizations.of(context).roomRewardReady
        : '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return GestureDetector(
      onTap: available ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.warning, AppColors.gold],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.danger,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: kFontFamily,
                fontFamilyFallback: kFontFallback,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
