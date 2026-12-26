import 'package:flutter/material.dart';

/// The parts of the app Athena can point at in her tour.
enum TourSpot {
  add,
  balance,
  figures,
  days,
  shortcuts,
  spending,
  recent,
  toPay,
  goals,
  periods,
  calendar,
  breakdown,
  profileTab,
  partner,
  account,
  preferences,
  athenaAi,
}

/// Where a [TourSpot] is on the screen, and how round its corners are.
@immutable
class TourTarget {
  const TourTarget(this.rect, this.radius);

  final Rect rect;
  final double radius;

  TourTarget inflate(double by) => TourTarget(rect.inflate(by), radius + by);

  static TourTarget lerp(TourTarget a, TourTarget b, double t) => TourTarget(
    Rect.lerp(a.rect, b.rect, t)!,
    a.radius + (b.radius - a.radius) * t,
  );

  /// The same place, give or take a rounding error.
  bool near(TourTarget? other) =>
      other != null &&
      (rect.topLeft - other.rect.topLeft).distance < 0.1 &&
      (rect.bottomRight - other.rect.bottomRight).distance < 0.1;
}

/// Marks [child] as [spot], so Athena's tour can find it. Changes nothing
/// about how it looks. The same spot may be marked twice, such as a header
/// and the rows under it: the tour then shows both together.
class TourMark extends StatefulWidget {
  const TourMark(this.spot, {required this.child, super.key, this.radius = 20});

  final TourSpot spot;
  final double radius;
  final Widget child;

  static final Map<TourSpot, Set<_TourMarkState>> _marks = {};

  /// Where [spot] is now, or null while its screen has not been opened. Call
  /// it after a frame, not while building.
  static TourTarget? find(TourSpot spot) {
    TourTarget? found;
    for (final mark in _marks[spot] ?? const <_TourMarkState>{}) {
      final box = mark.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if (box.size.isEmpty) continue;
      // The screens are drawn at Figma's width and scaled to the phone.
      final rect = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      final radius = mark.widget.radius * rect.width / box.size.width;
      found = found == null
          ? TourTarget(rect, radius)
          : TourTarget(found.rect.expandToInclude(rect), found.radius);
    }
    return found;
  }

  /// What scrolls [spot] up and down, if anything does.
  static ScrollPosition? scrollOf(TourSpot spot) {
    for (final mark in _marks[spot] ?? const <_TourMarkState>{}) {
      final scroll = Scrollable.maybeOf(mark.context, axis: Axis.vertical);
      if (scroll != null) return scroll.position;
    }
    return null;
  }

  @override
  State<TourMark> createState() => _TourMarkState();
}

class _TourMarkState extends State<TourMark> {
  void _add() => (TourMark._marks[widget.spot] ??= {}).add(this);
  void _remove(TourSpot spot) => TourMark._marks[spot]?.remove(this);

  @override
  void initState() {
    super.initState();
    _add();
  }

  @override
  void didUpdateWidget(TourMark old) {
    super.didUpdateWidget(old);
    if (old.spot == widget.spot) return;
    _remove(old.spot);
    _add();
  }

  @override
  void dispose() {
    _remove(widget.spot);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
