import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Small animation helpers built on Flutter's own animation classes.
/// Everything here respects the system "reduce motion" setting
/// (MediaQuery.disableAnimations): content then appears at rest.
abstract final class Motion {
  /// Endless loops (floating, pulsing). Tests turn them off so
  /// pumpAndSettle can settle (see test/flutter_test_config.dart).
  static bool loopsEnabled = true;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static const Duration enter = Duration(milliseconds: 520);
  static const Curve spring = Curves.easeOutBack;
  static const Curve settle = Curves.easeOutCubic;

  /// Goes a touch past the end and comes back.
  static const Curve pop = Cubic(0.34, 1.4, 0.64, 1);
}

/// Fades a child in while it rises [offsetY] px and grows from [fromScale],
/// after [delay]. Plays once, when first built.
class EntranceMotion extends StatefulWidget {
  const EntranceMotion({
    required this.child,
    super.key,
    this.delay = Duration.zero,
    this.duration = Motion.enter,
    this.offsetY = 12,
    this.fromScale = 1,
    this.curve = Motion.settle,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;
  final double fromScale;
  final Curve curve;

  @override
  State<EntranceMotion> createState() => _EntranceMotionState();
}

class _EntranceMotionState extends State<EntranceMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay.inMicroseconds /
          (widget.delay + widget.duration).inMicroseconds,
      1,
      curve: widget.curve,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed) {
      Motion.reduced(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final t = _t.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.offsetY),
            child: Transform.scale(
              scale: widget.fromScale + (1 - widget.fromScale) * t,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Grows a child from its center along the x axis (a line being drawn).
class DrawLineMotion extends StatelessWidget {
  const DrawLineMotion({
    required this.child,
    super.key,
    this.delay = const Duration(milliseconds: 220),
  });

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final total = delay + const Duration(milliseconds: 480);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: Curves.easeInOutCubic,
      ),
      child: child,
      builder: (context, t, child) => Transform(
        transform: Matrix4.diagonal3Values(t, 1, 1),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// A gentle endless loop: [FloatMotion.float] bobs up and down,
/// [FloatMotion.hop] jumps with a squash on landing, [FloatMotion.pulse]
/// breathes the opacity.
class FloatMotion extends StatefulWidget {
  const FloatMotion.float({
    required this.child,
    super.key,
    this.amplitude = 5,
    this.period = const Duration(milliseconds: 2600),
  }) : _kind = _Loop.float;

  const FloatMotion.hop({
    required this.child,
    super.key,
    this.amplitude = 9,
    this.period = const Duration(milliseconds: 900),
  }) : _kind = _Loop.hop;

  const FloatMotion.pulse({
    required this.child,
    super.key,
    this.period = const Duration(milliseconds: 1800),
  }) : amplitude = 0,
       _kind = _Loop.pulse;

  final Widget child;
  final double amplitude;
  final Duration period;
  final _Loop _kind;

  @override
  State<FloatMotion> createState() => _FloatMotionState();
}

enum _Loop { float, hop, pulse }

class _FloatMotionState extends State<FloatMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = Motion.loopsEnabled && !Motion.reduced(context);
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        switch (widget._kind) {
          case _Loop.float:
            final dy = math.sin(t * 2 * math.pi) * widget.amplitude;
            return Transform.translate(offset: Offset(0, dy), child: child);
          case _Loop.hop:
            // Up and down in the first 60%, then a short squash and rest.
            final up = t < 0.6 ? math.sin(t / 0.6 * math.pi) : 0.0;
            final squash = t >= 0.6 && t < 0.75
                ? math.sin((t - 0.6) / 0.15 * math.pi) * 0.08
                : 0.0;
            return Transform.translate(
              offset: Offset(0, -up * widget.amplitude),
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(1 + squash, 1 - squash, 1),
                child: child,
              ),
            );
          case _Loop.pulse:
            final o = 0.55 + 0.45 * (0.5 + 0.5 * math.cos(t * 2 * math.pi));
            return Opacity(opacity: o, child: child);
        }
      },
    );
  }
}

/// Shrinks a button slightly while it is pressed.
class PressMotion extends StatefulWidget {
  const PressMotion({required this.child, super.key, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressMotion> createState() => _PressMotionState();
}

class _PressMotionState extends State<PressMotion> {
  bool _down = false;

  void _set(bool v) {
    if (widget.enabled && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: Motion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Eases to its child's new height when rows come or go. With "reduce
/// motion" on it takes the new height at once (AnimatedSize itself fails
/// when given no duration).
class GrowMotion extends StatelessWidget {
  const GrowMotion({required this.duration, required this.child, super.key});

  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => Motion.reduced(context)
      ? child
      : AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: child,
        );
}
