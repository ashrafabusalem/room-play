import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// Returns six digits, an empty string to remove a PIN, or null on cancel.
Future<String?> showRoomPinDialog(
  BuildContext context, {
  bool management = false,
  bool protected = false,
  Future<RoomPinDetails> Function()? loadCurrentPin,
}) => showDialog<String>(
  context: context,
  builder: (_) => _RoomPinDialog(
    management: management,
    protected: protected,
    loadCurrentPin: loadCurrentPin,
  ),
);

class _RoomPinDialog extends StatefulWidget {
  const _RoomPinDialog({
    required this.management,
    required this.protected,
    this.loadCurrentPin,
  });

  final bool management;
  final bool protected;
  final Future<RoomPinDetails> Function()? loadCurrentPin;

  @override
  State<_RoomPinDialog> createState() => _RoomPinDialogState();
}

class _RoomPinDialogState extends State<_RoomPinDialog> {
  final _controller = TextEditingController();
  bool _visible = false;
  Future<RoomPinDetails>? _currentPin;

  @override
  void initState() {
    super.initState();
    if (widget.management) _currentPin = widget.loadCurrentPin?.call();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(widget.management ? l.roomPinSettings : l.roomPinEntryTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.management ? l.roomPinManageBody : l.roomPinEntryBody),
          const SizedBox(height: 16),
          TextField(
            key: ValueKey(
              widget.management ? 'room-pin-manage' : 'room-pin-entry',
            ),
            controller: _controller,
            autofocus: !widget.management,
            obscureText: !_visible,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.roomPinHint,
              suffixIcon: IconButton(
                tooltip: _visible ? l.roomPinHide : l.roomPinShow,
                icon: Icon(
                  _visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                ),
                onPressed: () => setState(() => _visible = !_visible),
              ),
            ),
          ),
          if (widget.management && _currentPin != null)
            FutureBuilder<RoomPinDetails>(
              future: _currentPin,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(
                    key: ValueKey('room-pin-loading'),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      Text(l.roomPinLoadFailed),
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _currentPin = widget.loadCurrentPin!();
                        }),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l.roomPinRetry),
                      ),
                    ],
                  );
                }
                final details = snapshot.data;
                if (details?.needsReset == true) {
                  return Text(
                    l.roomPinNeedsReset,
                    key: const ValueKey('room-pin-needs-reset'),
                  );
                }
                final pin = details?.pin;
                if (pin == null) return const SizedBox.shrink();
                return Container(
                  key: const ValueKey('room-pin-current'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(l.roomPinCurrent),
                      const SizedBox(height: 4),
                      SelectableText(
                        pin,
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      actions: [
        if (widget.management && widget.protected)
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(l.roomPinRemove),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          onPressed: _controller.text.length == 6
              ? () => Navigator.pop(context, _controller.text)
              : null,
          child: Text(widget.management ? l.roomPinSet : l.roomPinEnter),
        ),
      ],
    );
  }
}
