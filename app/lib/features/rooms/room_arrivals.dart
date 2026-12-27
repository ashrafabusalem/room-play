import 'package:flutter/material.dart';

import '../../core/theme/appearance_controller.dart';
import '../../data/models.dart';
import '../../widgets/entrance_banner.dart';
import '../../widgets/game_motion.dart';

/// The join response is the baseline, not a batch of new arrivals. Both polling
/// and realtime updates replace the same room roster.
class RoomArrivals extends StatefulWidget {
  const RoomArrivals({
    super.key,
    required this.members,
    required this.visible,
    required this.showSelf,
    this.enabled = true,
  });

  /// Off drops arrivals instead of saving them up for later.
  final bool enabled;
  final List<AppUser> members;
  final bool visible;
  final bool showSelf;

  @override
  State<RoomArrivals> createState() => _RoomArrivalsState();
}

class _RoomArrivalsState extends State<RoomArrivals> {
  final _waiting = <AppUser>[];
  AppUser? _active;
  bool _reduced = false;
  bool _current = false;

  EntranceStyle _style(AppUser member) =>
      EntranceStyle.values
          .where((s) => s.name == member.entranceStyle)
          .firstOrNull ??
      EntranceStyle.nova;

  @override
  void initState() {
    super.initState();
    if (widget.showSelf) _enqueueSelf();
  }

  void _enqueueSelf() {
    final me = widget.members.where((m) => m.isMe).firstOrNull;
    if (me != null && _style(me) != EntranceStyle.off) _waiting.insert(0, me);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = gameMotionDuration(context, 1) == Duration.zero;
    _current = ModalRoute.isCurrentOf(context) != false;
    _advance();
  }

  @override
  void didUpdateWidget(RoomArrivals oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.members, widget.members)) {
      final previous = {for (final m in oldWidget.members) m.id: m.entranceId};
      final present = {for (final m in widget.members) (m.id, m.entranceId)};
      bool left(AppUser m) => !present.contains((m.id, m.entranceId));
      _waiting.removeWhere(left);
      if (_active != null && left(_active!)) _active = null;
      for (final m in widget.members) {
        if (m.isMe || m.id.isEmpty || _style(m) == EntranceStyle.off) continue;
        if (!previous.containsKey(m.id) ||
            (m.entranceId != null && previous[m.id] != m.entranceId)) {
          _waiting.add(m);
        }
      }
    }
    if (!oldWidget.showSelf && widget.showSelf) _enqueueSelf();
    _advance();
  }

  void _advance() {
    final off = _reduced || !widget.enabled;
    if (off) _waiting.clear();
    if (off || !_current || !widget.visible) {
      _active = null;
      return;
    }
    if (_active == null && _waiting.isNotEmpty) _active = _waiting.removeAt(0);
  }

  @override
  Widget build(BuildContext context) {
    final guest = _active;
    if (guest == null) return const SizedBox.shrink();
    return Center(
      child: EntranceBanner(
        key: ValueKey((guest.id, guest.entranceId)),
        style: _style(guest),
        user: guest,
        onComplete: () {
          if (!mounted || _active != guest) return;
          setState(() {
            _active = null;
            _advance();
          });
        },
      ),
    );
  }
}
