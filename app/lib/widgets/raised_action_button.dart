import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_palette.dart';
import 'game_motion.dart';

/// Tactile purple CTA, or a quiet white-on-dark secondary action.
/// Keeps native button keyboard, focus, disabled and accessibility behavior.
class RaisedActionButton extends StatefulWidget {
  const RaisedActionButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.quiet = false,
    this.tooltip,
    this.compact = false,
  });
  final VoidCallback? onPressed;
  final Widget child;
  final IconData? icon;
  final bool quiet, compact;
  final String? tooltip;
  @override
  State<RaisedActionButton> createState() => _RaisedActionButtonState();
}

class _RaisedActionButtonState extends State<RaisedActionButton> {
  final _states = WidgetStatesController();
  @override
  void initState() {
    super.initState();
    _states.addListener(_changed);
  }

  void _changed() {
    // Native buttons can update disabled/focus states while laying out.
    // Repaint the decorative shell after that frame, never during child build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _states.removeListener(_changed);
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final pressed = _states.value.contains(WidgetState.pressed);
    final purple = enabled && !widget.quiet;
    final radius = BorderRadius.circular(widget.compact ? 14 : 18);
    final button = Padding(
      padding: EdgeInsets.only(bottom: widget.quiet ? 0 : 4),
      child: AnimatedContainer(
        duration: gameMotionDuration(context, 100),
        transform: Matrix4.translationValues(0, pressed && purple ? 3 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: purple
                ? [AppColors.primaryAlt, AppColors.primary]
                : [
                    AppPalette.of(context).surfaceHigh,
                    AppPalette.of(context).bgElevated,
                  ],
          ),
          border: Border.all(
            color: AppPalette.of(context).textPrimary
                .withValues(alpha: enabled ? .12 : .04),
          ),
          boxShadow: purple
              ? [
                  BoxShadow(
                    color: AppColors.heroFrom,
                    offset: Offset(0, pressed ? 1 : 4),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: .16),
                    blurRadius: pressed ? 4 : 14,
                    offset: const Offset(0, 5),
                  ),
                ]
              : [],
        ),
        child: FilledButton(
          statesController: _states,
          onPressed: widget.onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: purple
                ? Colors.white
                : AppPalette.of(context).textPrimary,
            disabledForegroundColor: AppPalette.of(context).textSecondary,
            shadowColor: Colors.transparent,
            elevation: 0,
            minimumSize: const Size(48, 48),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 12 : 20,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(borderRadius: radius),
            textStyle: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          child: widget.icon == null
              ? widget.child
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, size: 19),
                    const SizedBox(width: 8),
                    Flexible(child: widget.child),
                  ],
                ),
        ),
      ),
    );
    final tactile = PressFeedback(enabled: enabled, child: button);
    return widget.tooltip == null
        ? tactile
        : Tooltip(message: widget.tooltip!, child: tactile);
  }
}
