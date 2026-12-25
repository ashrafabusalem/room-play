import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/room_music_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';

class RoomMusicUploadSheet extends StatefulWidget {
  const RoomMusicUploadSheet({
    super.key,
    required this.roomId,
    required this.repository,
    this.onPickingChanged,
    this.picker,
  });
  final String roomId;
  final RoomMusicRepository repository;
  final ValueChanged<bool>? onPickingChanged;
  final Future<XFile?> Function()? picker;
  @override
  State<RoomMusicUploadSheet> createState() => _RoomMusicUploadSheetState();
}

class _RoomMusicUploadSheetState extends State<RoomMusicUploadSheet> {
  static const maxBytes = 24 * 1024 * 1024;
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(), _artist = TextEditingController();
  XFile? _file;
  int _bytes = 0;
  bool _picking = false, _uploading = false;
  String? _error;
  Future<void> _pick() async {
    if (_picking || _uploading) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _picking = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    widget.onPickingChanged?.call(true);
    try {
      final selected =
          await (widget.picker?.call() ??
              openFile(
                acceptedTypeGroups: [
                  XTypeGroup(
                    label: l.roomMusicChooseFile,
                    extensions: const [
                      'mp3',
                      'm4a',
                      'aac',
                      'ogg',
                      'wav',
                      'mp4',
                      'mov',
                      'webm',
                    ],
                    mimeTypes: const [
                      'audio/*',
                      'video/mp4',
                      'video/quicktime',
                      'video/webm',
                    ],
                    uniformTypeIdentifiers: const [
                      'public.audio',
                      'public.movie',
                    ],
                  ),
                ],
              ));
      if (selected == null || !mounted) return;
      final length = await selected.length();
      if (!mounted) return;
      final ext = selected.name.split('.').last.toLowerCase();
      if (length < 1 || length > maxBytes) {
        setState(() {
          _file = null;
          _bytes = 0;
          _error = l.roomMusicUploadSize;
        });
        return;
      }
      if (![
        'mp3',
        'm4a',
        'aac',
        'ogg',
        'wav',
        'mp4',
        'mov',
        'webm',
      ].contains(ext)) {
        setState(() {
          _file = null;
          _bytes = 0;
          _error = l.roomMusicUploadType;
        });
        return;
      }
      setState(() {
        _file = selected;
        _bytes = length;
        if (_title.text.trim().isEmpty) {
          final dot = selected.name.lastIndexOf('.');
          final name = dot > 0
              ? selected.name.substring(0, dot)
              : selected.name;
          _title.text = name.length > 160 ? name.substring(0, 160) : name;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = l.roomMusicUploadFailed);
    } finally {
      widget.onPickingChanged?.call(false);
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_uploading || _picking) return;
    final l = AppLocalizations.of(context);
    if (_file == null) {
      setState(() => _error = l.roomMusicChooseFile);
      return;
    }
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final bytes = await _file!.readAsBytes();
      if (bytes.isEmpty || bytes.length > maxBytes) {
        if (mounted) setState(() => _error = l.roomMusicUploadSize);
        return;
      }
      final result = await widget.repository.uploadSong(
        widget.roomId,
        bytes: bytes,
        filename: _file!.name,
        title: _title.text.trim(),
        artist: _artist.text.trim(),
      );
      if (mounted) Navigator.pop(context, result);
    } on ApiException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.statusCode == 413
              ? l.roomMusicUploadSize
              : error.statusCode == 403
              ? l.roomMusicUploadDenied
              : error.statusCode == 503
              ? l.roomMusicConversionUnavailable
              : error.statusCode == 422
              ? l.roomMusicUploadType
              : l.roomMusicUploadFailed,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.roomMusicUploadFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), p = AppPalette.of(context);
    final m = MediaQuery.of(context);
    final height = math.min(
      600.0,
      math.max(200.0, m.size.height - m.viewInsets.bottom - m.padding.top - 24),
    );
    return PopScope(
      canPop: !_uploading,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: m.viewInsets.bottom),
          child: SizedBox(
            height: height,
            child: Form(
              key: _form,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.roomMusicUploadTitle,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        CloseButton(
                          onPressed: _uploading
                              ? null
                              : () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l.roomMusicUploadHint,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            key: const Key('room-music-pick-file'),
                            onPressed: _picking || _uploading ? null : _pick,
                            icon: Icon(
                              _file == null
                                  ? Icons.audio_file_outlined
                                  : Icons.check_circle_outline,
                            ),
                            label: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                _file?.name ?? l.roomMusicChooseFile,
                                textDirection: _file == null
                                    ? null
                                    : directionOf(_file!.name),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (_file != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '${(_bytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          TextFormField(
                            key: const Key('room-music-upload-title'),
                            controller: _title,
                            enabled: !_uploading,
                            maxLength: 160,
                            decoration: InputDecoration(
                              labelText: l.roomMusicSongTitle,
                            ),
                            validator: (value) =>
                                value?.trim().isNotEmpty == true
                                ? null
                                : l.roomMusicTitleRequired,
                          ),
                          TextFormField(
                            key: const Key('room-music-upload-artist'),
                            controller: _artist,
                            enabled: !_uploading,
                            maxLength: 160,
                            decoration: InputDecoration(
                              labelText: l.roomMusicArtist,
                            ),
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                _error!,
                                key: const Key('room-music-upload-error'),
                                style: const TextStyle(color: AppColors.danger),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('room-music-upload-save'),
                        onPressed: _uploading || _picking ? null : _save,
                        icon: _uploading
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.cloud_upload_outlined),
                        label: Text(
                          _uploading
                              ? l.roomMusicUploading
                              : l.roomMusicUploadTitle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
