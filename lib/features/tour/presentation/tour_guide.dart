import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/material.dart';

/// Values from the Figma frames "Home Tutorial 6" (144:591) and "Profile
/// Tuts Partner 5" (144:2610): the page blurred, one button left sharp, and
/// Athena in a glass frame with a white bubble.
abstract final class TourSpec {
  static const double blur = 2;
  static Color veil(BuildContext c) =>
      c.pick(const Color(0x0DFFFFFF), const Color(0x33060A18));

  static const double frameRadius = 30;
  static Color frameLine(BuildContext c) =>
      c.pick(const Color(0xBA929292), const Color(0x73FFFFFF));
  static Color frameFill(BuildContext c) =>
      c.pick(const Color(0x24FFFFFF), const Color(0x14FFFFFF));

  /// Athena, and where the bubble starts beside her.
  static const double athena = 129;
  static const double bubbleLeft = 104;

  /// With larger text the bubble takes the whole width, under her.
  static const double athenaStacked = 84;

  /// The frame's distance from the sides of the phone, and its widest.
  static const double side = 19;
  static const double maxWidth = 460;

  static const double padTop = 22;
  static const double padBottom = 17;

  /// Between the sharp part and Athena.
  static const double gap = 12;

  static double athenaSize(BuildContext c) =>
      TextRoom.stacked(c) ? athenaStacked : athena;

  /// How tall the frame is around a bubble of [bubble].
  static double heightFor(BuildContext c, double bubble) =>
      _height(bubble, athenaSize(c), stacked: TextRoom.stacked(c));

  static double _height(double bubble, double art, {required bool stacked}) =>
      stacked
      ? 8 + art + bubble + padBottom
      : math.max(padTop + bubble + padBottom, art + 14);
}

/// One stop of the tour, over the whole screen: everything is blurred but
/// [target], and Athena says [message] beside it. Tapping [target] calls
/// [onTarget]; tapping anywhere else calls [onOutside].
///
/// Only draws: the tour itself is in `TourLayer`.
class TourGuide extends StatelessWidget {
  const TourGuide({
    required this.message,
    super.key,
    this.art = AthenaArt.wave,
    this.part,
    this.step,
    this.target,
    this.targetLabel,
    this.inside = false,
    this.demo,
    this.nextLabel = AppStrings.next,
    this.quietNext = false,
    this.onTarget,
    this.onOutside,
    this.onSkip,
    this.onBack,
    this.onNext,
    this.blur = 1,
    this.ready = true,
    this.bubbleKey,
  });

  final String message;
  final AthenaArt art;

  /// The part of the tour and the stop, such as "Home" and "2 of 19".
  final String? part;
  final String? step;

  final TourTarget? target;

  /// What tapping [target] does, for VoiceOver.
  final String? targetLabel;

  /// [target] is a button inside Athena's frame, pulsing to be tapped.
  final bool inside;

  /// A small example under the message.
  final Widget? demo;

  final String nextLabel;

  /// Shows Next as plain text, when tapping [target] is the way on.
  final bool quietNext;

  final VoidCallback? onTarget;
  final VoidCallback? onOutside;
  final VoidCallback? onSkip;
  final VoidCallback? onBack;
  final VoidCallback? onNext;

  /// How far the page is blurred, 0 to 1.
  final double blur;

  /// False while the page is still moving: Athena waits out of sight.
  final bool ready;
  final Key? bubbleKey;

  @override
  Widget build(BuildContext context) {
    final target = this.target;
    final stacked = TextRoom.stacked(context);

    Widget arrive(
      String id,
      Widget child, {
      int delay = 0,
      double offsetY = 0,
      double fromScale = 1,
      Curve curve = Motion.settle,
    }) => ready
        ? EntranceMotion(
            key: ValueKey('$id $message'),
            delay: Duration(milliseconds: delay),
            duration: const Duration(milliseconds: 380),
            offsetY: offsetY,
            fromScale: fromScale,
            curve: curve,
            child: child,
          )
        : Opacity(opacity: 0, child: child);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: ready ? onOutside : null,
            child: ClipPath(
              clipper: _AroundTarget(target),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: math.max(0.01, TourSpec.blur * blur),
                  sigmaY: math.max(0.01, TourSpec.blur * blur),
                ),
                child: ColoredBox(
                  color: TourSpec.veil(
                    context,
                  ).withValues(alpha: TourSpec.veil(context).a * blur),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !ready,
            child: CustomMultiChildLayout(
              delegate: _GuideLayout(
                target: target?.rect,
                inside: inside,
                stacked: stacked,
                safe: MediaQuery.paddingOf(context),
              ),
              children: [
                LayoutId(
                  id: _Part.frame,
                  child: IgnorePointer(
                    child: arrive('frame', const _Frame(), fromScale: 0.97),
                  ),
                ),
                LayoutId(
                  id: _Part.athena,
                  child: IgnorePointer(
                    child: arrive(
                      'athena',
                      AthenaImage(
                        art: art,
                        width: TourSpec.athenaSize(context),
                        height: TourSpec.athenaSize(context),
                        filterQuality: FilterQuality.medium,
                      ),
                      delay: 90,
                      offsetY: 18,
                      curve: Motion.spring,
                    ),
                  ),
                ),
                LayoutId(
                  id: _Part.bubble,
                  child: arrive(
                    'bubble',
                    _Bubble(
                      key: bubbleKey,
                      part: part,
                      step: step,
                      message: message,
                      demo: demo,
                      nextLabel: nextLabel,
                      quietNext: quietNext,
                      onSkip: onSkip,
                      onBack: onBack,
                      onNext: onNext,
                    ),
                    delay: 170,
                    offsetY: 6,
                    fromScale: 0.92,
                    curve: Motion.spring,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (target != null) ...[
          Positioned.fromRect(
            rect: target.rect,
            child: IgnorePointer(
              child: Opacity(
                opacity: blur,
                child: _Ring(radius: target.radius, pulse: inside && ready),
              ),
            ),
          ),
          if (ready && onTarget != null)
            Positioned.fromRect(
              // Never smaller than a fingertip.
              rect: Rect.fromCenter(
                center: target.rect.center,
                width: math.max(44, target.rect.width),
                height: math.max(44, target.rect.height),
              ),
              child: Semantics(
                button: true,
                label: targetLabel ?? nextLabel,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTarget,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// Everything but the target.
class _AroundTarget extends CustomClipper<Path> {
  const _AroundTarget(this.target);

  final TourTarget? target;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    final t = target;
    if (t != null && !t.rect.isEmpty) {
      path.addRRect(RRect.fromRectAndRadius(t.rect, Radius.circular(t.radius)));
    }
    return path;
  }

  @override
  bool shouldReclip(_AroundTarget old) => old.target != target;
}

/// Figma's glass frame.
class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TourSpec.frameFill(context),
      borderRadius: BorderRadius.circular(TourSpec.frameRadius),
      border: Border.all(color: TourSpec.frameLine(context)),
    ),
    child: const SizedBox.expand(),
  );
}

/// The line around what stays sharp. On a button it breathes, asking to be
/// tapped.
class _Ring extends StatelessWidget {
  const _Ring({required this.radius, required this.pulse});

  final double radius;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    final line = CustomPaint(
      painter: _RingPainter(radius: radius, width: pulse ? 2.5 : 1.5),
      child: const SizedBox.expand(),
    );
    return pulse
        ? FloatMotion.pulse(
            period: const Duration(milliseconds: 1400),
            child: line,
          )
        : line;
  }
}

/// A white line with a soft navy edge, so it also shows on a white card. Only
/// lines: nothing is painted over what is inside.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.radius, required this.width});

  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas
      ..drawRRect(
        ring.inflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 3
          ..color = const Color(0x801D3557)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawRRect(
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.radius != radius || old.width != width;
}

enum _Part { frame, athena, bubble }

/// Puts Athena beside the target. A button goes inside her frame with the
/// bubble over it (or under it, at the top of the screen), as in Figma; a
/// card gets the whole frame under it, or above it when there is no room.
class _GuideLayout extends MultiChildLayoutDelegate {
  _GuideLayout({
    required this.target,
    required this.inside,
    required this.stacked,
    required this.safe,
  });

  final Rect? target;
  final bool inside;
  final bool stacked;
  final EdgeInsets safe;

  @override
  void performLayout(Size size) {
    final top = safe.top + 4;
    final bottom = size.height - math.max(safe.bottom, 8);
    final width = math.min(size.width - 2 * TourSpec.side, TourSpec.maxWidth);
    final left = (size.width - width) / 2;
    final bubbleLeft = left + (stacked ? 14 : TourSpec.bubbleLeft);

    final art = layoutChild(_Part.athena, BoxConstraints.loose(size)).height;
    final t = target;
    final holds = inside && t != null && t.left >= left + (stacked ? art : 110);
    final taken = TourSpec.padTop + TourSpec.padBottom + (stacked ? art : 0);
    final bubble = layoutChild(
      _Part.bubble,
      BoxConstraints(
        minWidth: left + width - 14 - bubbleLeft,
        maxWidth: left + width - 14 - bubbleLeft,
        maxHeight: math.max(
          120,
          bottom - top - taken - (holds ? t.height + 2 * TourSpec.gap : 0),
        ),
      ),
    );

    final Rect frame;
    final double bubbleTop;
    final double feet;
    if (holds) {
      final floor = t.bottom + 14;
      var over = t.top - TourSpec.gap - bubble.height;
      if (stacked) over = math.min(over, floor - art - bubble.height);
      if (over - TourSpec.padTop / 2 >= top) {
        final roof = math.min(over - TourSpec.padTop, floor - art - 14);
        frame = Rect.fromLTRB(left, math.max(top, roof), left + width, floor);
        bubbleTop = over;
        feet = floor;
      } else {
        final roof = t.top - 14;
        bubbleTop = math.max(
          t.bottom + TourSpec.gap,
          stacked ? roof + art + 4 : 0,
        );
        final low = math.max(
          bubbleTop + bubble.height + TourSpec.padBottom,
          roof + art + 14,
        );
        frame = Rect.fromLTRB(left, roof, left + width, low);
        feet = stacked ? bubbleTop + 2 : low;
      }
    } else {
      final height = TourSpec._height(bubble.height, art, stacked: stacked);
      final double y;
      if (t == null) {
        y = (top + bottom - height) / 2;
      } else if (t.bottom + TourSpec.gap + height <= bottom) {
        y = t.bottom + TourSpec.gap;
      } else if (t.top - TourSpec.gap - height >= top) {
        y = t.top - TourSpec.gap - height;
      } else {
        // No room beside it: the end of the screen it is further from.
        y = bottom - t.bottom >= t.top - top ? bottom - height : top;
      }
      frame = Rect.fromLTWH(left, math.max(top, y), width, height);
      feet = stacked ? frame.top + 8 + art + 2 : frame.bottom;
      bubbleTop = stacked
          ? frame.top + 8 + art
          : frame.top + (height - bubble.height + 5) / 2;
    }

    layoutChild(_Part.frame, BoxConstraints.tight(frame.size));
    positionChild(_Part.frame, frame.topLeft);
    positionChild(_Part.athena, Offset(left - 5, feet - art));
    positionChild(_Part.bubble, Offset(bubbleLeft, bubbleTop));
  }

  @override
  bool shouldRelayout(_GuideLayout old) =>
      old.target != target ||
      old.inside != inside ||
      old.stacked != stacked ||
      old.safe != safe;
}

/// Figma's speech bubble: white, with one small corner towards Athena. The
/// buttons are in it, so they never sit on the blurred page.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.nextLabel,
    required this.quietNext,
    super.key,
    this.part,
    this.step,
    this.demo,
    this.onSkip,
    this.onBack,
    this.onNext,
  });

  final String message;
  final String? part;
  final String? step;
  final Widget? demo;
  final String nextLabel;
  final bool quietNext;
  final VoidCallback? onSkip;
  final VoidCallback? onBack;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final small = HomeSpec.text(
      context,
      11,
      weight: FontWeight.w600,
      color: HomeSpec.muted(context),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(4),
        ),
        boxShadow: [
          cssShadow(0, 2, 3, const Color(0x0A000000)),
          cssShadow(0, 4, 14, const Color(0x1F1D3557)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(right: 6),
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (part != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  part!,
                                  style: small.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: HomeSpec.link(context),
                                  ),
                                ),
                              ),
                              if (step != null) Text(step!, style: small),
                            ],
                          ),
                        ),
                      Text(
                        message,
                        style: HomeSpec.text(
                          context,
                          13,
                          weight: FontWeight.w500,
                          color: context.fade(0xB3),
                          height: 1.4,
                        ),
                      ),
                      if (demo != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 9, bottom: 5),
                          child: ExcludeSemantics(child: demo),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onSkip != null)
                  _WordButton(label: AppStrings.skipTour, onTap: onSkip!)
                else
                  const SizedBox.shrink(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onBack != null) _BackButton(onTap: onBack!),
                    if (onNext != null)
                      Flexible(
                        child: quietNext
                            ? _WordButton(
                                label: nextLabel,
                                onTap: onNext!,
                                strong: true,
                              )
                            : _PillButton(label: nextLabel, onTap: onNext!),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Plain words in a tap area of 44.
class _WordButton extends StatelessWidget {
  const _WordButton({
    required this.label,
    required this.onTap,
    this.strong = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool strong;

  @override
  Widget build(BuildContext context) => _Tap(
    label: label,
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: strong ? 8 : 0),
      child: Text(
        label,
        style: HomeSpec.text(
          context,
          12.5,
          weight: strong ? FontWeight.w800 : FontWeight.w600,
          color: strong ? HomeSpec.link(context) : HomeSpec.muted(context),
        ),
      ),
    ),
  );
}

/// The navy button of Home's Payment Due card.
class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Tap(
    label: label,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 32, minWidth: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: context.pick(AppColors.navy, AppColors.darkHeaderEnd),
        borderRadius: BorderRadius.circular(50),
        boxShadow: [cssShadow(0, 1, 1.8, const Color(0x40000000))],
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: HomeSpec.text(
            context,
            13,
            weight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Tap(
    label: AppStrings.tourBack,
    onTap: onTap,
    child: Icon(
      Icons.chevron_left_rounded,
      size: 24,
      color: HomeSpec.muted(context),
    ),
  );
}

class _Tap extends StatelessWidget {
  const _Tap({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: PressMotion(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        ),
      ),
    ),
  );
}
