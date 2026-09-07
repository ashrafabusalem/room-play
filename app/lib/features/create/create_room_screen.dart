import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/widgets/auth_field.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  XFile? _image;
  XFile? _background;
  Uint8List? _imageBytes;
  Uint8List? _backgroundBytes;
  String _language = 'EN';
  String _tag = 'chatting';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = AuthScope.of(context);
    try {
      final room = await RoomRepository(auth.api, currentUserId: auth.publicId)
          .create(
            name: _name.text.trim(),
            language: _language,
            tag: _tag,
            description: _description.text.trim(),
          );
      var completed = room;
      final repository = RoomRepository(auth.api, currentUserId: auth.publicId);
      if (_image != null && _imageBytes != null) {
        try {
          completed = await repository.uploadRoomImage(
            room.id,
            _imageBytes!,
            _image!.name,
            'image',
          );
        } catch (_) {}
      }
      if (_background != null && _backgroundBytes != null) {
        try {
          completed = await repository.uploadRoomImage(
            room.id,
            _backgroundBytes!,
            _background!.name,
            'background',
          );
        } catch (_) {}
      }
      if (!mounted) return;
      Navigator.of(context).pop(completed);
    } on ApiException catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error.errorFor('name') ??
              error.serverMessage ??
              AppLocalizations.of(context).errorUnexpected,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).errorUnexpected);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topics = <String, String>{
      'chatting': l10n.createRoomTopicChatting,
      'gaming': l10n.createRoomTopicGaming,
      'music': l10n.createRoomTopicMusic,
      'party': l10n.createRoomTopicParty,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createRoomTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.gutter),
            children: [
              AuthField(
                label: l10n.createRoomName,
                controller: _name,
                icon: Icons.mic_rounded,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return l10n.createRoomNameRequired;
                  if (name.length < 2) return l10n.createRoomNameShort;
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _description,
                maxLength: 300,
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.roomDescription),
              ),
              const SizedBox(height: 10),
              if (_imageBytes != null || _backgroundBytes != null)
                Row(
                  children: [
                    Expanded(
                      child: _ImagePreview(
                        bytes: _imageBytes,
                        label: l10n.roomChooseImage,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ImagePreview(
                        bytes: _backgroundBytes,
                        label: l10n.roomChooseBackground,
                      ),
                    ),
                  ],
                ),
              if (_imageBytes != null || _backgroundBytes != null)
                const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 88,
                        );
                        if (file != null && mounted) {
                          final bytes = await file.readAsBytes();
                          if (mounted) {
                            setState(() {
                              _image = file;
                              _imageBytes = bytes;
                            });
                          }
                        }
                      },
                      icon: const Icon(Icons.image_rounded),
                      label: Text(
                        _image == null
                            ? l10n.roomChooseImage
                            : l10n.roomImageSelected,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 88,
                        );
                        if (file != null && mounted) {
                          final bytes = await file.readAsBytes();
                          if (mounted) {
                            setState(() {
                              _background = file;
                              _backgroundBytes = bytes;
                            });
                          }
                        }
                      },
                      icon: const Icon(Icons.wallpaper_rounded),
                      label: Text(
                        _background == null
                            ? l10n.roomChooseBackground
                            : l10n.roomImageSelected,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _Label(l10n.createRoomLanguage),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'EN', label: Text('English')),
                  ButtonSegment(value: 'AR', label: Text('العربية')),
                ],
                selected: {_language},
                onSelectionChanged: (value) =>
                    setState(() => _language = value.first),
              ),
              const SizedBox(height: 22),
              _Label(l10n.createRoomTopic),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: topics.entries
                    .map(
                      (entry) => ChoiceChip(
                        label: Text(entry.value),
                        selected: _tag == entry.key,
                        onSelected: (_) => setState(() => _tag = entry.key),
                      ),
                    )
                    .toList(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 18),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.createRoomSubmit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.bytes, required this.label});
  final Uint8List? bytes;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: bytes == null
              ? const ColoredBox(color: AppColors.surfaceHigh)
              : Image.memory(bytes!, fit: BoxFit.cover),
        ),
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.success),
          const SizedBox(width: 4),
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    ],
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontFamily: kFontFamily,
      fontFamilyFallback: kFontFallback,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    ),
  );
}
