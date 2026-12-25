import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../profile/public_profile_screen.dart';
import '../profile/social_hub_screen.dart';
import '../../widgets/game_motion.dart';

/// Compact and full profiles share the same modal route above the room.
class RoomProfilePanel extends StatefulWidget {
  const RoomProfilePanel({
    super.key,
    required this.userId,
    required this.onClose,
    required this.onGift,
    this.initialCompact = false,
  });

  final String userId;
  final VoidCallback onClose;
  final ValueChanged<String> onGift;
  final bool initialCompact;

  @override
  State<RoomProfilePanel> createState() => _RoomProfilePanelState();
}

class _RoomProfilePanelState extends State<RoomProfilePanel> {
  late final _pages = <({String userId, bool compact, int? tab, String? name})>[
    (
      userId: widget.userId,
      compact: widget.initialCompact,
      tab: null,
      name: null,
    ),
  ];

  bool get _canGoBack =>
      _pages.length > 1 || (widget.initialCompact && !_pages.last.compact);

  void _back() {
    if (!_canGoBack) return widget.onClose();
    setState(() {
      if (_pages.length > 1) {
        _pages.removeLast();
      } else {
        _pages[0] = (
          userId: widget.userId,
          compact: true,
          tab: null,
          name: null,
        );
      }
    });
  }

  void _openProfile(String userId) {
    setState(() {
      if (userId == _pages.last.userId && _pages.last.tab == null) {
        _pages[_pages.length - 1] = (
          userId: userId,
          compact: false,
          tab: null,
          name: null,
        );
      } else {
        _pages.add((userId: userId, compact: false, tab: null, name: null));
      }
    });
  }

  void _openSocial(int tab, String userId, String? name) => setState(() {
    _pages.add((userId: userId, compact: false, tab: tab, name: name));
  });

  @override
  Widget build(BuildContext context) {
    final page = _pages.last;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final available = (media.size.height - media.padding.top - keyboard).clamp(
      0.0,
      media.size.height,
    );
    final height = (media.size.height * (page.compact ? .64 : .90)).clamp(
      0.0,
      available,
    );
    return PopScope<String>(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: AnimatedContainer(
          key: const ValueKey('room-profile-panel'),
          duration: gameMotionDuration(context, 300),
          curve: Curves.easeOutCubic,
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppPalette.of(context).bgElevated,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              if (page.compact)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: CloseButton(
                    key: const ValueKey('room-profile-close'),
                    onPressed: widget.onClose,
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _pages.length - 1,
                  sizing: StackFit.expand,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      if (_pages[i].tab != null)
                        SocialHubScreen(
                          active: i == _pages.length - 1,
                          key: ValueKey('social-$i-${_pages[i].userId}'),
                          initialTab: _pages[i].tab!,
                          userId: _pages[i].userId,
                          userName: _pages[i].name,
                          onOpenProfile: _openProfile,
                          onPanelBack: _back,
                          onPanelClose: widget.onClose,
                        )
                      else
                        PublicProfileScreen(
                          key: ValueKey('profile-$i-${_pages[i].userId}'),
                          userId: _pages[i].userId,
                          inRoom: true,
                          compact: _pages[i].compact,
                          onOpenFullProfile: () =>
                              _openProfile(_pages[i].userId),
                          onOpenProfile: _openProfile,
                          onOpenSocial: _openSocial,
                          onPanelBack: _back,
                          onPanelClose: widget.onClose,
                          panelCanGoBack: _canGoBack,
                          onGift: () => widget.onGift(_pages[i].userId),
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
}
