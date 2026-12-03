import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Motion primitives that give the app a calm, tactile feel: springy press
/// feedback, staggered entrances, a bouncing heart and soft tab fades.

/// iOS-style bouncing scroll everywhere, without the Android glow.
class SmoothScrollBehavior extends MaterialScrollBehavior {
  const SmoothScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Set<PointerDeviceKind> get dragDevices => {...super.dragDevices, PointerDeviceKind.mouse, PointerDeviceKind.trackpad};
}

/// Shrinks slightly while pressed and springs back on release, like a
/// listing card. Tap handling stays with [onTap].
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = .965, this.haptic = true});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down && mounted) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: widget.onTap == null ? null : (_) => _set(true),
    onTapCancel: () => _set(false),
    onTapUp: (_) => _set(false),
    onTap: widget.onTap == null
        ? null
        : () {
            if (widget.haptic) HapticFeedback.selectionClick();
            widget.onTap!();
          },
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: Duration(milliseconds: _down ? 110 : 320),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// Fades and slides its child up when first built. [index] staggers a list.
class FadeInUp extends StatefulWidget {
  const FadeInUp({super.key, required this.child, this.index = 0, this.offset = 24});
  final Widget child;
  final int index;
  final double offset;
  @override
  State<FadeInUp> createState() => _FadeInUpState();
}

class _FadeInUpState extends State<FadeInUp> with SingleTickerProviderStateMixin {
  // The stagger delay is part of the animation itself (no timers), so
  // widget tests can settle it with pumpAndSettle.
  late final int _delay = 60 * widget.index.clamp(0, 8);
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 520 + _delay))..forward();
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Interval(_delay / (520 + _delay), 1, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    _t; // starts the entrance animation before the first build
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _t.value,
      child: Transform.translate(offset: Offset(0, (1 - _t.value) * widget.offset), child: child),
    ),
  );
}

/// A heart that pops when it becomes filled.
class AnimatedHeart extends StatefulWidget {
  const AnimatedHeart({super.key, required this.saved, this.size = 26, this.overlay = true, this.color = const Color(0xFF1769FF), this.outline = const Color(0xFF222222)});
  final bool saved;
  final double size;
  final bool overlay;
  final Color color;
  final Color outline;
  @override
  State<AnimatedHeart> createState() => _AnimatedHeartState();
}

class _AnimatedHeartState extends State<AnimatedHeart> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: .7).chain(CurveTween(curve: Curves.easeOut)), weight: 25),
    TweenSequenceItem(tween: Tween<double>(begin: .7, end: 1.25).chain(CurveTween(curve: Curves.easeOut)), weight: 35),
    TweenSequenceItem(tween: Tween<double>(begin: 1.25, end: 1.0).chain(CurveTween(curve: Curves.elasticOut)), weight: 40),
  ]).animate(_c);

  @override
  void didUpdateWidget(covariant AnimatedHeart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.saved && !oldWidget.saved) {
      HapticFeedback.lightImpact();
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: widget.overlay
        ? Stack(alignment: Alignment.center, children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.favorite_rounded, key: ValueKey(widget.saved), size: widget.size, color: widget.saved ? widget.color : Colors.black.withValues(alpha: .4)),
            ),
            Icon(Icons.favorite_border_rounded, size: widget.size, color: Colors.white),
          ])
        : AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
            child: Icon(
              widget.saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(widget.saved),
              size: widget.size,
              color: widget.saved ? widget.color : widget.outline,
            ),
          ),
  );
}

/// Like [IndexedStack] (keeps every child alive), but cross-fades and lifts
/// the newly selected child into place.
class FadeIndexedStack extends StatefulWidget {
  const FadeIndexedStack({super.key, required this.index, required this.children, this.duration = const Duration(milliseconds: 260)});
  final int index;
  final List<Widget> children;
  final Duration duration;
  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration, value: 1);

  @override
  void didUpdateWidget(covariant FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: t,
      child: AnimatedBuilder(
        animation: t,
        builder: (context, child) => Transform.translate(offset: Offset(0, (1 - t.value) * 10), child: child),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}

/// Bottom-navigation icon that bounces when it becomes selected.
class BounceIcon extends StatelessWidget {
  const BounceIcon({super.key, required this.icon, required this.color, this.selected = false});
  final IconData icon;
  final Color color;
  final bool selected;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(selected),
    tween: Tween<double>(begin: selected ? .75 : 1.0, end: 1.0),
    duration: const Duration(milliseconds: 420),
    curve: Curves.elasticOut,
    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
    child: Icon(icon, color: color),
  );
}

/// Smooth sheet timing used by modal bottom sheets.
const travelSheetAnimation = AnimationStyle(
  duration: Duration(milliseconds: 420),
  reverseDuration: Duration(milliseconds: 260),
  curve: Curves.easeOutCubic,
);
