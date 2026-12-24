import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Shows one of the tabs and slides between them in the direction of travel:
/// going right, the new page comes in from the right over the old one, and
/// back again. Every tab stays alive, so its scroll position is kept. With
/// "reduce motion" on it simply switches.
class TabTransition extends StatefulWidget {
  const TabTransition({required this.index, required this.children, super.key});

  final int index;
  final List<Widget> children;

  static const Duration duration = Duration(milliseconds: 340);

  /// How far the old page drifts the same way, as a share of the width. Less
  /// than the new one, so it reads as lying underneath.
  static const double drift = 0.25;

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
        final way = to > _from ? 1.0 : -1.0;
        final p = Curves.easeOutCubic.transform(_c.value);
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
            for (final i in order)
              Offstage(
                key: ValueKey(i),
                offstage: i != to && !(moving && i == _from),
                child: TickerMode(
                  enabled: i == to,
                  child: IgnorePointer(
                    ignoring: i != to,
                    child: FractionalTranslation(
                      translation: Offset(
                        !moving
                            ? 0
                            : i == to
                            ? way * (1 - p)
                            : -way * TabTransition.drift * p,
                        0,
                      ),
                      child: RepaintBoundary(child: widget.children[i]),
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
