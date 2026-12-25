import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/room_country.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/blurred_network_image.dart';
import '../../widgets/room_thumbnail.dart';
import 'country_picker.dart';
import 'room_seat_count_selector.dart';

Future<void> showRoomSettingsSheet(
  BuildContext context, {
  required Room room,
  required RoomRepository rooms,
  required ValueChanged<Room> onSaved,
  required Future<Room> Function(String action) onAction,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  enableDrag: false,
  constraints: const BoxConstraints(maxWidth: double.infinity),
  backgroundColor: AppPalette.of(context).bgElevated,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => RoomSettingsSheet(
    room: room,
    rooms: rooms,
    onSaved: onSaved,
    onAction: onAction,
  ),
);

class RoomSettingsSheet extends StatefulWidget {
  const RoomSettingsSheet({
    super.key,
    required this.room,
    required this.rooms,
    required this.onSaved,
    required this.onAction,
  });
  final Room room;
  final RoomRepository rooms;
  final ValueChanged<Room> onSaved;
  final Future<Room> Function(String action) onAction;
  @override
  State<RoomSettingsSheet> createState() => _RoomSettingsSheetState();
}

class _RoomSettingsSheetState extends State<RoomSettingsSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.room.name);
  late final _description = TextEditingController(
    text: widget.room.description ?? '',
  );
  late Room _visualRoom = widget.room;
  late String _language = widget.room.language;
  late String _type = widget.room.roomType;
  late String _tag = widget.room.tag.toLowerCase();
  late String? _country = widget.room.countryCode;
  late int _seats =
      RoomSeatCountSelector.choices.contains(widget.room.seats.length)
      ? widget.room.seats.length
      : 10;
  late bool _locked = widget.room.isLocked;
  List<RoomCountry> _countries = const [];
  int _tab = 0;
  bool _saving = false, _actionBusy = false, _loadingCountries = false;
  String? _error;
  bool get _busy => _saving || _actionBusy;
  bool get _dirty =>
      _name.text.trim() != widget.room.name ||
      _description.text.trim() != (widget.room.description ?? '') ||
      _language != widget.room.language ||
      _type != widget.room.roomType ||
      _tag != widget.room.tag.toLowerCase() ||
      _country != widget.room.countryCode ||
      _seats !=
          (RoomSeatCountSelector.choices.contains(widget.room.seats.length)
              ? widget.room.seats.length
              : 10) ||
      _locked != widget.room.isLocked;

  @override
  void initState() {
    super.initState();
    _name.addListener(_textChanged);
    _description.addListener(_textChanged);
    unawaited(_loadCountries());
  }

  void _textChanged() {
    if (mounted) setState(() => _error = null);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    if (_loadingCountries) return;
    _loadingCountries = true;
    try {
      final countries = await widget.rooms.countries();
      if (mounted) setState(() => _countries = countries);
    } catch (_) {
      // Opening settings never waits for country discovery.
    } finally {
      if (mounted) setState(() => _loadingCountries = false);
    }
  }

  Future<void> _pickCountry() async {
    FocusScope.of(context).unfocus();
    if (_countries.isEmpty) await _loadCountries();
    if (!mounted) return;
    if (_countries.isEmpty) {
      setState(() => _error = AppLocalizations.of(context).errorNetwork);
      return;
    }
    final selected = await showRoomCountryPicker(
      context,
      _countries,
      selectedCode: _country,
    );
    if (mounted && selected != null) setState(() => _country = selected.code);
  }

  Future<void> _action(String action) async {
    FocusScope.of(context).unfocus();
    if (action == 'close') {
      Navigator.pop(context);
      await widget.onAction(action);
      return;
    }
    setState(() {
      _actionBusy = true;
      _error = null;
    });
    try {
      final updated = await widget.onAction(action);
      if (mounted) setState(() => _visualRoom = updated);
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).errorNetwork);
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_name.text.trim().length < 2) {
      setState(() => _tab = 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _form.currentState?.validate();
      });
      return;
    }
    if (!_form.currentState!.validate()) {
      setState(() => _tab = 0);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final room = await widget.rooms.updateSettings(
        widget.room.id,
        name: _name.text.trim(),
        description: _description.text.trim(),
        language: _language,
        tag: _tag,
        isLocked: _locked,
        countryCode: _country,
        seatCount: _seats,
        roomType: _type,
      );
      if (!mounted) return;
      widget.onSaved(room);
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = AppLocalizations.of(context).errorNetwork;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return PopScope(
      canPop: !_saving,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: .96,
          child: SafeArea(
            top: false,
            child: Column(
              key: const ValueKey('room-settings-sheet'),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 12),
                  child: Row(
                    children: [
                      RoomThumbnail(room: _visualRoom, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.roomSettingsTitle,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _visualRoom.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l.commonCancel,
                        onPressed: _busy ? null : () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        for (final (index, key, label, icon) in [
                          (
                            0,
                            'details',
                            l.roomSettingsTabDetails,
                            Icons.tune_rounded,
                          ),
                          (
                            1,
                            'layout',
                            l.roomSettingsTabLayout,
                            Icons.event_seat_outlined,
                          ),
                          (
                            2,
                            'access',
                            l.roomSettingsTabAccess,
                            Icons.shield_outlined,
                          ),
                        ])
                          Expanded(
                            child: Semantics(
                              selected: _tab == index,
                              button: true,
                              child: Material(
                                color: _tab == index
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  key: ValueKey('room-settings-tab-$key'),
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: _busy
                                      ? null
                                      : () {
                                          FocusScope.of(context).unfocus();
                                          setState(() => _tab = index);
                                        },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 11,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          icon,
                                          size: 16,
                                          color: _tab == index
                                              ? Colors.white
                                              : p.textSecondary,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                              color: _tab == index
                                                  ? Colors.white
                                                  : p.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: IgnorePointer(
                    ignoring: _busy,
                    child: Form(
                      key: _form,
                      child: IndexedStack(
                        index: _tab,
                        children: [
                          _details(l, p),
                          _layout(l, p),
                          _access(l, p),
                        ],
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.bgElevated,
                    border: Border(top: BorderSide(color: p.divider)),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      10,
                      16,
                      12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _error!,
                              key: const ValueKey('room-settings-error'),
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => Navigator.pop(context),
                                child: Text(l.commonCancel),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                key: const ValueKey('room-settings-save'),
                                onPressed: _busy || !_dirty ? null : _save,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                ),
                                child: _saving
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(l.roomSettingsSaving),
                                          ),
                                        ],
                                      )
                                    : Text(l.profileSave),
                              ),
                            ),
                          ],
                        ),
                        if (_actionBusy)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              l.roomSettingsWorking,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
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
    );
  }

  Widget _details(AppLocalizations l, AppPalette p) {
    final country = _countries
        .where((item) => item.code == _country)
        .firstOrNull;
    return ListView(
      key: const PageStorageKey('room-settings-details'),
      padding: const EdgeInsets.all(16),
      children: [
        _SettingsCard(
          title: l.roomSettingsDetails,
          children: [
            TextFormField(
              key: const ValueKey('room-settings-name'),
              controller: _name,
              maxLength: 80,
              textInputAction: TextInputAction.next,
              validator: (value) => (value ?? '').trim().length < 2
                  ? l.createRoomNameShort
                  : null,
              decoration: InputDecoration(
                labelText: l.createRoomName,
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('room-settings-description'),
              controller: _description,
              maxLength: 300,
              minLines: 2,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.roomDescription),
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              initialValue: _language,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.createRoomLanguage),
              items: const [
                DropdownMenuItem(value: 'EN', child: Text('English')),
                DropdownMenuItem(value: 'AR', child: Text('العربية')),
              ],
              onChanged: (value) => setState(() => _language = value!),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _tag,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.createRoomTopic),
              items: [
                for (final (value, title) in [
                  ('chatting', l.createRoomTopicChatting),
                  ('gaming', l.createRoomTopicGaming),
                  ('music', l.createRoomTopicMusic),
                  ('party', l.createRoomTopicParty),
                ])
                  DropdownMenuItem(value: value, child: Text(title)),
              ],
              onChanged: (value) => setState(() => _tag = value!),
            ),
          ],
        ),
        _SettingsCard(
          title: l.roomsCountry,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Text(
                country?.flag ?? '🌐',
                style: const TextStyle(fontSize: 26),
              ),
              title: Text(
                country?.name(Localizations.localeOf(context).languageCode) ??
                    _country ??
                    l.roomsCountryOptional,
              ),
              trailing: _loadingCountries
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                    ),
              onTap: _loadingCountries ? null : _pickCountry,
            ),
            if (_country != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(() => _country = null),
                  child: Text(l.roomsClearCountry),
                ),
              ),
          ],
        ),
        _SettingsCard(
          title: l.roomSettingsAppearance,
          children: [
            Row(
              children: [
                Expanded(
                  child: _artTile(
                    l.roomChooseImage,
                    Icons.add_a_photo_outlined,
                    'image',
                    p,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _artTile(
                    l.roomChooseBackground,
                    Icons.wallpaper_rounded,
                    'background',
                    p,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _artTile(String title, IconData icon, String action, AppPalette p) {
    final url = action == 'image'
        ? _visualRoom.imageUrl
        : _visualRoom.backgroundUrl;
    return Material(
      color: p.surfaceAlt,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: ValueKey('room-settings-$action'),
        onTap: () => _action(action),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 64,
                  width: double.infinity,
                  child: url == null
                      ? Icon(icon, color: AppColors.primary, size: 28)
                      : BlurredNetworkImage(url: url, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _layout(AppLocalizations l, AppPalette p) => ListView(
    key: const PageStorageKey('room-settings-layout'),
    padding: const EdgeInsets.all(16),
    children: [
      _SettingsCard(
        title: l.roomTypeTitle,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (value, title, icon) in [
                  ('normal', l.roomTypeNormal, Icons.forum_outlined),
                  (
                    'wedding',
                    l.roomTypeWedding,
                    Icons.favorite_outline_rounded,
                  ),
                  ('cinema', l.roomTypeCinema, Icons.theaters_outlined),
                  ('courtroom', l.roomTypeCourtroom, Icons.gavel_rounded),
                ])
                  SizedBox(
                    width: (constraints.maxWidth - 8) / 2,
                    child: Material(
                      color: _type == value
                          ? AppColors.primary.withValues(alpha: .12)
                          : p.surfaceAlt,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: _type == value ? AppColors.primary : p.divider,
                        ),
                      ),
                      child: Semantics(
                        selected: _type == value,
                        button: true,
                        child: InkWell(
                          key: ValueKey('room-type-$value'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() {
                            _type = value;
                            if (value == 'courtroom' && _seats < 6) {
                              _seats = 6;
                            }
                          }),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Icon(
                                  icon,
                                  color: _type == value
                                      ? AppColors.primary
                                      : p.textSecondary,
                                  size: 26,
                                ),
                                const SizedBox(height: 7),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (_type == value) ...[
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(switch (_type) {
            'wedding' => l.roomTypeWeddingBody,
            'cinema' => l.roomTypeCinemaBody,
            'courtroom' => l.roomTypeCourtroomBody,
            _ => l.roomTypeNormalBody,
          }, style: TextStyle(color: p.textSecondary, fontSize: 12)),
        ],
      ),
      _SettingsCard(
        title: l.roomSeatCount,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final count in RoomSeatCountSelector.choices.where(
                  (count) => _type != 'courtroom' || count >= 6,
                ))
                  SizedBox(
                    width: (constraints.maxWidth - 8) / 2,
                    child: Material(
                      color: _seats == count
                          ? AppColors.primary.withValues(alpha: .12)
                          : p.surfaceAlt,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: _seats == count
                              ? AppColors.primary
                              : p.divider,
                        ),
                      ),
                      child: Semantics(
                        selected: _seats == count,
                        button: true,
                        child: InkWell(
                          key: ValueKey('room-seat-count-$count'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => _seats = count),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              children: [
                                RoomSeatLayoutPreview(
                                  count: count,
                                  selected: _seats == count,
                                  roomType: _type,
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        l.roomSeatCountOption(count),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    if (_seats == count) ...[
                                      const SizedBox(width: 5),
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.roomSeatCountHint,
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
        ],
      ),
    ],
  );

  Widget _access(AppLocalizations l, AppPalette p) => ListView(
    key: const PageStorageKey('room-settings-access'),
    padding: const EdgeInsets.all(16),
    children: [
      _SettingsCard(
        title: l.roomSettingsAccess,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.roomLockEntry),
            subtitle: Text(
              l.roomSettingsLockHint,
              style: const TextStyle(fontSize: 12),
            ),
            value: _locked,
            onChanged: (value) => setState(() => _locked = value),
          ),
          Divider(color: p.divider),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.pin_outlined, color: AppColors.primary),
            title: Text(l.roomPinSettings),
            subtitle: Text(
              _visualRoom.requiresPin
                  ? l.roomPinProtected
                  : l.roomSettingsNoPin,
            ),
            trailing: Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
            ),
            onTap: () => _action('pin'),
          ),
        ],
      ),
      _SettingsCard(
        title: l.roomSettingsManagement,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.person_off_outlined,
              color: AppColors.primary,
            ),
            title: Text(l.roomRestrictedUsers),
            trailing: Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
            ),
            onTap: () => _action('bans'),
          ),
        ],
      ),
      Material(
        color: AppColors.danger.withValues(alpha: p.light ? .06 : .10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.danger.withValues(alpha: .25)),
        ),
        child: ListTile(
          key: const ValueKey('room-settings-close'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: const Icon(
            Icons.power_settings_new_rounded,
            color: AppColors.danger,
          ),
          title: Text(
            l.roomCloseRoom,
            style: const TextStyle(
              color: AppColors.danger,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            l.roomCloseConfirmBody,
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          onTap: () => _action('close'),
        ),
      ),
    ],
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.divider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
