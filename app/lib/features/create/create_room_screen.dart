import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../widgets/image_crop_screen.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/room_repository.dart';
import '../../data/room_country.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/widgets/auth_field.dart';
import '../rooms/country_picker.dart';
import '../rooms/room_background_picker.dart';
import '../rooms/room_seat_count_selector.dart';
import '../rooms/room_type_selector.dart';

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
  RoomBackgroundChoice? _backgroundPreset;
  Uint8List? _imageBytes;
  Uint8List? _backgroundBytes;
  String _language = 'EN';
  String _tag = 'chatting';
  int _seatCount = 10;
  String _roomType = 'normal';
  String? _countryCode;
  List<RoomCountry> _countries = const [];
  bool _countriesLoaded = false;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_countriesLoaded) return;
    _countriesLoaded = true;
    final auth = AuthScope.of(context);
    _countryCode ??= auth.countryCode;
    RoomRepository(auth.api, currentUserId: auth.publicId)
        .countries()
        .then((value) {
          if (mounted) setState(() => _countries = value);
        })
        .catchError((Object _) {});
  }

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
            countryCode: _countryCode,
            seatCount: _seatCount,
            roomType: _roomType,
          );
      var completed = room;
      final repository = RoomRepository(auth.api, currentUserId: auth.publicId);
      if (_image != null && _imageBytes != null) {
        try {
          completed = await repository.uploadRoomImage(
            room.id,
            _imageBytes!,
            'room.png',
            'image',
          );
        } catch (_) {}
      }
      if ((_background != null || _backgroundPreset != null) &&
          _backgroundBytes != null) {
        try {
          completed = await repository.uploadRoomImage(
            room.id,
            _backgroundBytes!,
            _backgroundPreset?.filename ?? 'background.png',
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
              RoomSeatCountSelector(
                value: _seatCount,
                roomType: _roomType,
                onChanged: (value) => setState(() => _seatCount = value),
              ),
              const SizedBox(height: 16),
              RoomTypeSelector(
                value: _roomType,
                onChanged: (value) => setState(() {
                  _roomType = value;
                  if (value == 'courtroom' && _seatCount < 6) _seatCount = 6;
                }),
              ),
              const SizedBox(height: 16),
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
                          maxWidth: 3000,
                          maxHeight: 3000,
                        );
                        if (file != null && mounted) {
                          final source = await file.readAsBytes();
                          if (!context.mounted) return;
                          final bytes = await cropImage(
                            context,
                            source,
                            aspectRatio: 1,
                          );
                          if (bytes == null) return;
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
                        final choice = await showRoomBackgroundPicker(context);
                        if (choice == null || !mounted) return;
                        if (choice.isCustom) {
                          final file = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 88,
                            maxWidth: 3000,
                            maxHeight: 3000,
                          );
                          if (file == null || !mounted) return;
                          final source = await file.readAsBytes();
                          if (!context.mounted) return;
                          final bytes = await cropImage(
                            context,
                            source,
                            aspectRatio: 16 / 9,
                          );
                          if (bytes == null) return;
                          if (mounted) {
                            setState(() {
                              _background = file;
                              _backgroundPreset = null;
                              _backgroundBytes = bytes;
                            });
                          }
                        } else {
                          final data = await rootBundle.load(choice.assetPath!);
                          if (mounted) {
                            setState(() {
                              _background = null;
                              _backgroundPreset = choice;
                              _backgroundBytes = data.buffer.asUint8List();
                            });
                          }
                        }
                      },
                      icon: const Icon(Icons.wallpaper_rounded),
                      label: Text(
                        _background == null && _backgroundPreset == null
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
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text(
                  _countries
                          .where((c) => c.code == _countryCode)
                          .firstOrNull
                          ?.flag ??
                      '🌐',
                  style: const TextStyle(fontSize: 24),
                ),
                title: Text(
                  _countries
                          .where((c) => c.code == _countryCode)
                          .firstOrNull
                          ?.name(
                            Localizations.localeOf(context).languageCode,
                          ) ??
                      l10n.roomsCountryOptional,
                ),
                trailing: const Icon(Icons.keyboard_arrow_down_rounded),
                onTap: _countries.isEmpty
                    ? null
                    : () async {
                        final selected = await showRoomCountryPicker(
                          context,
                          _countries,
                        );
                        if (mounted && selected != null) {
                          setState(() => _countryCode = selected.code);
                        }
                      },
              ),
              if (_countryCode != null)
                TextButton(
                  onPressed: () => setState(() => _countryCode = null),
                  child: Text(l10n.roomsClearCountry),
                ),
              const SizedBox(height: 8),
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
              ? ColoredBox(color: AppPalette.of(context).surfaceHigh)
              : Image.memory(bytes!, fit: BoxFit.cover),
        ),
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 15,
            color: AppColors.success,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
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
    style: TextStyle(
      fontFamily: kFontFamily,
      fontFamilyFallback: kFontFallback,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppPalette.of(context).textSecondary,
    ),
  );
}
