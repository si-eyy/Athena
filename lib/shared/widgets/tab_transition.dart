import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Shows one of the tabs and pops the next one in: the old page fades out,
/// and the new one fades in while it grows into place. Every tab stays
/// alive, so its scroll position is kept. With "reduce motion" on it simply
/// switches.
class TabTransition extends StatefulWidget {
  const TabTransition({
    required this.index,
    required this.children,
    this.backdrop,
    super.key,
  });

  final int index;
  final List<Widget> children;

  /// The new page's own colour, shown around it while it grows so that its
  /// edges don't stand out.
  final Color? backdrop;

  static const Duration duration = Duration(milliseconds: 320);

  /// The size the new page starts at.
  static const double from = 0.92;

  /// The old page is gone early, so the two are never read as one.
  static const Curve fadeOut = Interval(0, 0.35, curve: Curves.easeOut);
  static const Curve fadeIn = Interval(0.15, 0.7, curve: Curves.easeOut);
  static const Curve grow = Interval(0.1, 1, curve: Motion.pop);

  @override
  State<TabTransition> createState() => _TabTransitionState();
}

class _TabTransitionState extends State<TabTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: TabTransition.duration,
    value: 1,
  );
  late int _from = widget.index;

  @override
  void didUpdateWidget(TabTransition old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    _from = old.index;
    if (Motion.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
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
      builder: (context, _) {
        final to = widget.index;
        final moving = _c.isAnimating && _from != to;
        final out = TabTransition.fadeOut.transform(_c.value);
        final grown = TabTransition.grow.transform(_c.value);
        // The new page is painted last, over the one being left.
        final order = [
          for (var i = 0; i < widget.children.length; i++)
            if (i != _from && i != to) i,
          if (_from != to) _from,
          to,
        ];
        return Stack(
          fit: StackFit.expand,
          children: [
            if (moving && widget.backdrop != null)
              ColoredBox(
                key: const ValueKey('backdrop'),
                color: widget.backdrop!,
              ),
            for (final i in order)
              Offstage(
                key: ValueKey(i),
                offstage: i != to && !(moving && i == _from && out < 1),
                child: TickerMode(
                  enabled: i == to,
                  child: IgnorePointer(
                    ignoring: i != to,
                    child: Opacity(
                      opacity: !moving
                          ? 1
                          : i == to
                          ? TabTransition.fadeIn.transform(_c.value)
                          : 1 - out,
                      child: Transform.scale(
                        scale: moving && i == to
                            ? TabTransition.from +
                                  (1 - TabTransition.from) * grown
                            : 1,
                        child: RepaintBoundary(child: widget.children[i]),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
