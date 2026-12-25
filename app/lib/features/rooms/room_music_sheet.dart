import 'dart:async';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';

import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_music_repository.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import 'room_music_audio.dart';
import 'room_music_player.dart';
import 'room_music_upload_sheet.dart';

class RoomMusicSheet extends StatefulWidget {
  const RoomMusicSheet({
    super.key,
    required this.room,
    required this.repository,
    required this.roomRepository,
    required this.isHost,
    required this.onChanged,
    this.onPickingAudioChanged,
    this.picker,
  });

  final Room room;
  final RoomMusicRepository repository;
  final RoomRepository roomRepository;
  final bool isHost;
  final ValueChanged<Room> onChanged;
  final ValueChanged<bool>? onPickingAudioChanged;
  final Future<XFile?> Function()? picker;

  @override
  State<RoomMusicSheet> createState() => _RoomMusicSheetState();
}

class _RoomMusicSheetState extends State<RoomMusicSheet> {
  final _youtubeLink = TextEditingController();
  late Future<List<RoomMusicTrack>> _tracks = widget.repository.tracks(
    roomId: widget.room.id,
  );
  List<RoomMusicUpload> _uploads = [];
  bool _uploadOpen = false;
  bool _uploadsRefreshing = false;
  late Room _room = widget.room;
  Timer? _refresh;
  late bool _youtube =
      widget.room.roomType == 'cinema' ||
      widget.room.music?.source == 'youtube';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.isHost) unawaited(_refreshUploads());
    _refresh = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_reload()),
    );
  }

  Future<void> _reload() async {
    if (!mounted || _busy) return;
    if (widget.isHost) unawaited(_refreshUploads());
    try {
      final room = await widget.roomRepository.show(_room.id);
      if (mounted && room.stateVersion >= _room.stateVersion) {
        setState(() => _room = room);
      }
    } catch (_) {
      // Room realtime and the screen's own polling remain available.
    }
  }

  Future<void> _refreshUploads() async {
    if (_uploadsRefreshing || !mounted) return;
    _uploadsRefreshing = true;
    try {
      final uploads = await widget.repository.uploads(_room.id);
      final existing = await _tracks.catchError(
        (Object _) => <RoomMusicTrack>[],
      );
      if (!mounted) return;
      final known = existing.map((t) => t.id).toSet();
      final added = uploads
          .map((u) => u.track)
          .whereType<RoomMusicTrack>()
          .where((t) => !known.contains(t.id))
          .toList();
      setState(() {
        _uploads = uploads.where((u) => u.status != 'ready').toList();
        if (added.isNotEmpty) _tracks = Future.value([...existing, ...added]);
      });
    } catch (_) {
    } finally {
      _uploadsRefreshing = false;
    }
  }

  Future<void> _uploadSong() async {
    if (_uploadOpen || _busy || !widget.isHost) return;
    _uploadOpen = true;
    FocusScope.of(context).unfocus();
    try {
      final upload = await showModalBottomSheet<RoomMusicUpload>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => RoomMusicUploadSheet(
          roomId: _room.id,
          repository: widget.repository,
          onPickingChanged: widget.onPickingAudioChanged,
          picker: widget.picker,
        ),
      );
      if (upload == null || !mounted) return;
      final existing = await _tracks.catchError(
        (Object _) => <RoomMusicTrack>[],
      );
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      setState(() {
        _youtube = false;
        if (upload.track != null) {
          _tracks = Future.value([
            ...existing.where((t) => t.id != upload.track!.id),
            upload.track!,
          ]);
        } else {
          _uploads = [upload, ..._uploads.where((u) => u.id != upload.id)];
        }
      });
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            upload.status == 'ready'
                ? l.roomMusicUploadReady
                : l.roomMusicConversionQueued,
          ),
        ),
      );
    } finally {
      _uploadOpen = false;
    }
  }

  Widget _uploadStatus(RoomMusicUpload upload, AppLocalizations l) {
    final failed = upload.status == 'failed';
    final message = failed
        ? switch (upload.errorCode) {
            'no_audio' => l.roomMusicVideoNoAudio,
            'too_long' => l.roomMusicVideoTooLong,
            'access_changed' => l.roomMusicUploadDenied,
            _ => l.roomMusicConversionFailed,
          }
        : upload.status == 'queued'
        ? l.roomMusicConversionQueued
        : l.roomMusicConverting;
    return Material(
      color: AppPalette.of(context).surfaceHigh,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        leading: failed
            ? const Icon(Icons.error_outline, color: AppColors.danger)
            : const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
        title: Text(
          upload.title,
          textDirection: directionOf(upload.title),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(message),
      ),
    );
  }

  Future<void> _apply(Future<Room> Function() action) async {
    if (_busy) return;
    final audio = RoomMusicAudioScope.maybeOf(context);
    setState(() => _busy = true);
    try {
      final room = await action();
      if (!mounted) return;
      setState(() => _room = room);
      widget.onChanged(room);
      if (room.music == null && audio != null) unawaited(audio.stop());
      FocusScope.of(context).unfocus();
    } on ApiException catch (error) {
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.statusCode == 422 && _youtube
                ? l.roomMusicInvalidLink
                : l.roomMusicUnavailable,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).roomMusicUnavailable),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _refresh?.cancel();
    _youtubeLink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final height = math.min(
      580.0,
      math.max(
        210.0,
        media.size.height - media.viewInsets.bottom - media.padding.top - 24,
      ),
    );
    final music = _room.music;
    final title = music?.source == 'library'
        ? music?.track?.titleFor(Localizations.localeOf(context).languageCode)
        : music?.source == 'youtube'
        ? l.roomMusicYouTube
        : null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: SizedBox(
          height: height,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.roomMusicTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppPalette.of(context).surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          if (music?.playing == true)
                            const RoomMusicEqualizer(
                              playing: true,
                              keyPrefix: 'room-music-sheet-now-playing',
                            )
                          else
                            const Icon(
                              Icons.music_note_rounded,
                              color: AppColors.accent,
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.roomMusicNowPlaying,
                                  style: TextStyle(
                                    color: AppPalette.of(context).textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  title ?? l.roomMusicNotPlaying,
                                  textDirection: directionOf(
                                    title ?? l.roomMusicNotPlaying,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.isHost) ...[
                      const SizedBox(height: 12),
                      FutureBuilder<List<RoomMusicTrack>>(
                        future: _tracks,
                        builder: (context, snapshot) {
                          final tracks =
                              snapshot.data ?? const <RoomMusicTrack>[];
                          final currentId = music?.track?.id;
                          final previousId =
                              music?.source == 'library' && currentId != null
                              ? adjacentRoomMusicTrackId(
                                  tracks,
                                  currentId,
                                  next: false,
                                )
                              : null;
                          final nextId =
                              music?.source == 'library' && currentId != null
                              ? adjacentRoomMusicTrackId(
                                  tracks,
                                  currentId,
                                  next: true,
                                )
                              : null;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _transportButton(
                                key: const ValueKey(
                                  'room-music-sheet-previous',
                                ),
                                icon: Icons.skip_previous_rounded,
                                tooltip: l.roomMusicPrevious,
                                onPressed: _busy || previousId == null
                                    ? null
                                    : () => _apply(
                                        () => widget.repository.startTrack(
                                          _room.id,
                                          previousId,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 28),
                              _transportButton(
                                key: const ValueKey('room-music-sheet-toggle'),
                                icon: music?.playing == true
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                tooltip: music?.playing == true
                                    ? l.roomMusicPause
                                    : l.roomMusicResume,
                                onPressed: _busy || music == null
                                    ? null
                                    : () => _apply(
                                        () => widget.repository.control(
                                          _room.id,
                                          music.playing ? 'pause' : 'resume',
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 28),
                              _transportButton(
                                key: const ValueKey('room-music-sheet-next'),
                                icon: Icons.skip_next_rounded,
                                tooltip: l.roomMusicNext,
                                onPressed: _busy || nextId == null
                                    ? null
                                    : () => _apply(
                                        () => widget.repository.startTrack(
                                          _room.id,
                                          nextId,
                                        ),
                                      ),
                              ),
                            ],
                          );
                        },
                      ),
                      Center(
                        child: OutlinedButton.icon(
                          key: const ValueKey('room-music-sheet-stop'),
                          onPressed: _busy || music == null
                              ? null
                              : () => _apply(
                                  () => widget.repository.control(
                                    _room.id,
                                    'stop',
                                  ),
                                ),
                          icon: const Icon(Icons.stop_rounded),
                          label: Text(l.roomMusicStop),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(
                              color: AppPalette.of(context).line,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (!widget.isHost)
                      Text(
                        l.roomMusicOwnerOnly,
                        style: TextStyle(
                          color: AppPalette.of(context).textSecondary,
                        ),
                      )
                    else ...[
                      Wrap(
                        spacing: 10,
                        children: [
                          ChoiceChip(
                            label: Text(l.roomMusicLibrary),
                            selected: !_youtube,
                            onSelected: (_) => setState(() => _youtube = false),
                          ),
                          ChoiceChip(
                            label: Text(l.roomMusicYouTube),
                            selected: _youtube,
                            onSelected: (_) => setState(() => _youtube = true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('room-music-upload-button'),
                        onPressed: _busy || _uploadOpen ? null : _uploadSong,
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: Text(l.roomMusicUploadTitle),
                      ),
                      for (final upload in _uploads)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _uploadStatus(upload, l),
                        ),
                      const SizedBox(height: 14),
                      if (_youtube) ...[
                        TextField(
                          key: const ValueKey('room-music-youtube-link'),
                          controller: _youtubeLink,
                          keyboardType: TextInputType.url,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: l.roomMusicLinkHint,
                            prefixIcon: const Icon(Icons.link_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          key: const ValueKey('room-music-start-youtube'),
                          onPressed: _busy
                              ? null
                              : () => _apply(
                                  () => widget.repository.startYoutube(
                                    _room.id,
                                    _youtubeLink.text.trim(),
                                  ),
                                ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(l.roomMusicStart),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l.roomMusicTapPlay,
                          style: TextStyle(
                            color: AppPalette.of(context).textSecondary,
                          ),
                        ),
                      ] else
                        FutureBuilder<List<RoomMusicTrack>>(
                          future: _tracks,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Text(l.roomMusicUnavailable);
                            }
                            if (!snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final tracks = snapshot.data!;
                            if (tracks.isEmpty) {
                              return Text(l.roomMusicNoTracks);
                            }
                            return Column(
                              children: [
                                for (final track in tracks)
                                  _trackTile(track, music, l),
                              ],
                            );
                          },
                        ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      l.roomMusicRightsNotice,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _transportButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) => IconButton(
    key: key,
    icon: Icon(icon, size: 32),
    tooltip: tooltip,
    color: AppColors.accent,
    onPressed: onPressed,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
  );

  Widget _trackTile(
    RoomMusicTrack track,
    RoomMusic? music,
    AppLocalizations l,
  ) {
    final isCurrent =
        music?.source == 'library' && music?.track?.id == track.id;
    final playing = isCurrent && music?.playing == true;
    final title = track.titleFor(Localizations.localeOf(context).languageCode);
    return AnimatedContainer(
      key: ValueKey('room-music-track-${track.id}'),
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isCurrent
            ? AppColors.accent.withValues(alpha: 0.14)
            : AppPalette.of(context).surfaceHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? AppColors.accent : AppPalette.of(context).line,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppPalette.of(context).surface,
          child: playing
              ? RoomMusicEqualizer(
                  playing: true,
                  keyPrefix: 'room-music-track-equalizer-${track.id}',
                )
              : Icon(
                  isCurrent ? Icons.pause_rounded : Icons.music_note_rounded,
                  color: isCurrent
                      ? AppColors.accent
                      : AppPalette.of(context).textSecondary,
                ),
        ),
        title: Text(title, textDirection: directionOf(title)),
        subtitle: track.artist == null
            ? null
            : Text(track.artist!, textDirection: directionOf(track.artist!)),
        trailing: IconButton(
          tooltip: playing
              ? l.roomMusicPause
              : isCurrent
              ? l.roomMusicResume
              : l.roomMusicStart,
          icon: Icon(
            playing
                ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_fill_rounded,
            color: AppColors.accent,
          ),
          onPressed: _busy
              ? null
              : () => _apply(
                  () => playing
                      ? widget.repository.control(_room.id, 'pause')
                      : isCurrent
                      ? widget.repository.control(_room.id, 'resume')
                      : widget.repository.startTrack(_room.id, track.id),
                ),
        ),
      ),
    );
  }
}
