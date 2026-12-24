import 'dart:math' as math;

import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Turns every [Bone] below it into a grey placeholder while [show] is true.
/// One light sweeps across them all, in step.
///
/// The screens keep their real cards and only the figures are covered, so
/// nothing moves when the data arrives.
class SkeletonScope extends StatefulWidget {
  const SkeletonScope({
    required this.show,
    required this.child,
    super.key,
    this.animate = true,
  });

  /// True until there is something real to show.
  final bool show;

  /// False when loading has stopped without an answer: the placeholders
  /// stay, but nothing pretends to be on its way.
  final bool animate;
  final Widget child;

  /// Whether placeholders are showing here.
  static bool showing(BuildContext context) =>
      _SkeletonData.of(context)?.show ?? false;

  @override
  State<SkeletonScope> createState() => _SkeletonScopeState();
}

class _SkeletonScopeState extends State<SkeletonScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  void _sync() {
    final run =
        widget.show &&
        widget.animate &&
        Motion.loopsEnabled &&
        !Motion.reduced(context);
    if (run && !_sweep.isAnimating) {
      _sweep.repeat();
    } else if (!run && _sweep.isAnimating) {
      _sweep.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SkeletonScope old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.show && widget.animate;
    return Semantics(
      container: busy,
      explicitChildNodes: busy,
      liveRegion: busy,
      label: busy ? AppStrings.loading : null,
      child: _SkeletonData(
        show: widget.show,
        sweep: _sweep,
        child: widget.child,
      ),
    );
  }
}

class _SkeletonData extends InheritedWidget {
  const _SkeletonData({
    required this.show,
    required this.sweep,
    required super.child,
  });

  final bool show;
  final Animation<double> sweep;

  static _SkeletonData? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkeletonData>();

  @override
  bool updateShouldNotify(_SkeletonData old) =>
      old.show != show || old.sweep != sweep;
}

/// Covers [child] with a rounded bar while its [SkeletonScope] is loading,
/// then fades to the real thing. It always takes the child's own space.
/// Screen readers skip it until then, so nobody hears a made-up zero.
class Bone extends StatelessWidget {
  const Bone({
    required this.child,
    super.key,
    this.width,
    this.radius = 6,
    this.onHeader = false,
    this.solid = false,
    this.align = Alignment.centerLeft,
  }) : ring = null,
       inset = 0;

  /// A ring, for the donut charts.
  const Bone.ring({required double thickness, super.key, this.inset = 0})
    : child = const SizedBox.expand(),
      width = null,
      radius = 0,
      onHeader = false,
      solid = true,
      align = Alignment.center,
      ring = thickness;

  final Widget child;

  /// The bar's width when the placeholder text is not a good guide.
  final double? width;
  final double radius;

  /// White glass on the blue headers; grey on cards.
  final bool onHeader;

  /// Fills the child's whole box. Text bars are slimmer than their line.
  final bool solid;

  /// Which edge a [width] narrower or wider than the child hangs from.
  final Alignment align;
  final double? ring;

  /// How far a ring sits inside its box.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final data = _SkeletonData.of(context);
    if (data == null) return child;
    final (base, light) = onHeader
        ? (const Color(0x3DFFFFFF), const Color(0x70FFFFFF))
        : (
            context.pick(const Color(0xFFE3E9F3), const Color(0xFF2E3A60)),
            context.pick(const Color(0xFFF5F8FC), const Color(0xFF46557F)),
          );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: data.show ? 1 : 0),
      duration: Motion.reduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (context, cover, child) => CustomPaint(
        foregroundPainter: _BonePainter(
          context: context,
          sweep: data.sweep,
          cover: cover,
          base: base,
          light: light,
          width: width,
          radius: radius,
          solid: solid,
          align: align,
          ring: ring,
          inset: inset,
        ),
        child: Opacity(opacity: 1 - cover, child: child),
      ),
      child: ExcludeSemantics(excluding: data.show, child: child),
    );
  }
}

class _BonePainter extends CustomPainter {
  _BonePainter({
    required this.context,
    required this.sweep,
    required this.cover,
    required this.base,
    required this.light,
    required this.width,
    required this.radius,
    required this.solid,
    required this.align,
    required this.ring,
    required this.inset,
  }) : super(repaint: cover == 0 ? null : sweep);

  final BuildContext context;
  final Animation<double> sweep;

  /// 1 hides the child completely, 0 shows it.
  final double cover;
  final Color base;
  final Color light;
  final double? width;
  final double radius;
  final bool solid;
  final Alignment align;
  final double? ring;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    if (cover == 0 || size.isEmpty) return;
    // The light is placed on the screen, not on the bar, so it crosses the
    // page as one band.
    final box = context.findRenderObject();
    final x = box is RenderBox && box.attached
        ? box.localToGlobal(Offset.zero).dx
        : 0.0;
    const screen = 390.0;
    const band = screen * 0.6;
    final at = -band + (screen + band) * sweep.value - x;
    Color faded(Color c) => c.withValues(alpha: c.a * cover);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [faded(base), faded(light), faded(base)],
      ).createShader(Rect.fromLTWH(at, 0, band, math.max(size.height, 1)));

    final ring = this.ring;
    if (ring != null) {
      canvas.drawCircle(
        size.center(Offset.zero),
        (size.shortestSide - ring) / 2 - inset,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring,
      );
      return;
    }
    final w = width ?? size.width;
    final h = solid ? size.height : size.height * 0.62;
    final rect = Rect.fromLTWH(
      (size.width - w) * (align.x + 1) / 2,
      (size.height - h) / 2,
      w,
      h,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(math.min(radius, h / 2))),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BonePainter old) =>
      old.cover != cover ||
      old.base != base ||
      old.light != light ||
      old.width != width ||
      old.sweep != sweep;
}
