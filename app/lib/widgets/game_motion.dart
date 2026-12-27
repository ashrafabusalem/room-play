import 'package:flutter/material.dart';

Duration gameMotionDuration(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// Pointer feedback only: native buttons keep their semantics, focus and taps.
class PressFeedback extends StatefulWidget {
  const PressFeedback({
    super.key,
    required this.child,
    this.glow = false,
    this.enabled = true,
  });
  final Widget child;
  final bool glow;
  final bool enabled;
  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled
        ? (_) => setState(() => _pressed = true)
        : null,
    onPointerUp: (_) => setState(() => _pressed = false),
    onPointerCancel: (_) => setState(() => _pressed = false),
    child: AnimatedScale(
      key: const ValueKey('game-press-feedback'),
      scale: _pressed && gameMotionDuration(context, 100) != Duration.zero
          ? .96
          : 1,
      duration: gameMotionDuration(context, 100),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: gameMotionDuration(context, 100),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow:
              widget.glow &&
                  _pressed &&
                  gameMotionDuration(context, 100) != Duration.zero
              ? [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary
                        .withValues(alpha: .3),
                    blurRadius: 16,
                  ),
                ]
              : [],
        ),
        child: widget.child,
      ),
    ),
  );
}

class GameArrival extends StatelessWidget {
  const GameArrival({super.key, this.play = true, required this.child});

  /// False shows the child in place, for content that is not new.
  final bool play;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: play ? 0 : 1, end: 1),
    duration: gameMotionDuration(context, 160),
    curve: Curves.easeOutCubic,
    builder: (_, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 6 * (1 - value)),
        child: child,
      ),
    ),
    child: child,
  );
}

/// A single shimmer pass; never an endless battery-consuming loading loop.
class GameShimmer extends StatelessWidget {
  const GameShimmer({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (gameMotionDuration(context, 1000) == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -3, end: 3),
      duration: const Duration(milliseconds: 1000),
      builder: (_, value, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment(value - 1, 0),
          end: Alignment(value + 1, 0),
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: .12),
            Colors.transparent,
          ],
        ).createShader(rect),
        child: child,
      ),
      child: child,
    );
  }
}

class GamePageTransitionsBuilder extends PageTransitionsBuilder {
  const GamePageTransitionsBuilder();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (gameMotionDuration(context, 180) == Duration.zero) return child;
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(
          Tween(begin: const Offset(0, .025), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}
