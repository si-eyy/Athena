import 'dart:math' as math;

import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/figma_canvas.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Exact values from the Figma onboarding frames ("Starting Point", 1-7).
abstract final class OnbSpec {
  static Color page(BuildContext c) =>
      c.pick(Colors.white, AppColors.darkBottom);
  static Color ink(BuildContext c) => c.pick(Colors.black, AppColors.darkText);
  static Color soft(BuildContext c) =>
      c.pick(const Color.fromRGBO(0, 0, 0, 0.39), AppColors.darkMuted);
  static Color intro(BuildContext c) =>
      c.pick(const Color.fromRGBO(0, 0, 0, 0.52), AppColors.darkText);
  static Color segmentFill(BuildContext c) =>
      c.pick(const Color(0xFFD9D9D9), AppColors.darkTrack);
  static Color segmentBorder(BuildContext c) =>
      c.pick(const Color.fromRGBO(10, 25, 49, 0.5), AppColors.darkOutline);
  static const Color segmentBlue = Color(0xFF4C70FF);

  /// Where the segment gradient would end (#2E4399) if it ran its full
  /// 46.4 px; the 29.6 px pill only reaches part of the way.
  static const Color segmentBlueEnd = Color(0xFF3E5BD3);
  static const Color rule = Color(0xFF6998F0);
  static List<Color> cta(BuildContext c) => c.isDark
      ? const [AppColors.darkCtaStart, AppColors.darkCtaEnd]
      : const [AppColors.buttonStart, AppColors.buttonEnd];

  /// Left edges of the eight segments in frames 1-7.
  static const List<double> segmentX = [61, 96, 130, 164, 198, 232, 266, 300];
  static const double segmentY = 146;

  static TextStyle text(
    BuildContext context,
    double size,
    double lineHeight, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    FontStyle style = FontStyle.normal,
  }) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: size,
    height: lineHeight / size,
    // CSS splits the extra line height evenly above and below.
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: weight,
    fontStyle: style,
    color: color ?? soft(context),
  );

  /// 13 px / 15 px, black at 39%: the tour text and "Tap to next".
  static TextStyle body(BuildContext context) => text(context, 13, 15);
}

/// The eight-segment bar ("LOADING" in Figma). [filled] segments are blue.
/// [offset] nudges the bar; the Starting Point frame has it 3 px right and
/// 1 px lower than frames 1-7.
List<Widget> onbProgress({required int filled, Offset offset = Offset.zero}) =>
    [
      for (var i = 0; i < OnbSpec.segmentX.length; i++)
        figmaBox(
          x: OnbSpec.segmentX[i] + offset.dx,
          y: OnbSpec.segmentY + offset.dy,
          w: 30,
          h: 11,
          child: _Segment(filled: i < filled),
        ),
    ];

class _Segment extends StatelessWidget {
  const _Segment({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        children: [
          Container(
            width: 28.313,
            height: 11,
            decoration: BoxDecoration(
              color: OnbSpec.segmentFill(context),
              borderRadius: BorderRadius.circular(5.5),
              border: Border.all(color: OnbSpec.segmentBorder(context)),
            ),
          ),
          // A newly reached segment fills from the left.
          TweenAnimationBuilder<double>(
            tween: Tween(end: filled ? 1 : 0),
            duration: Motion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => t <= 0
                ? const SizedBox.shrink()
                : Positioned(
                    left: 0,
                    top: 0.28,
                    child: Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: Container(
                        width: 10.7 + (29.6 - 10.7) * t,
                        height: 10.7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5.35),
                          gradient: const LinearGradient(
                            colors: [
                              OnbSpec.segmentBlue,
                              OnbSpec.segmentBlueEnd,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The thin blue line under each illustration (150 x 1, soft shadow).
Positioned onbRule(double x, double y) => figmaBox(
  x: x,
  y: y,
  w: 150,
  h: 1,
  child: DecoratedBox(
    decoration: BoxDecoration(
      color: Color.alphaBlend(
        const Color.fromRGBO(0, 0, 0, 0.14),
        OnbSpec.rule,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color.fromRGBO(0, 0, 0, 0.25),
          blurRadius: 6.2,
          spreadRadius: -2,
        ),
      ],
    ),
  ),
);

/// An Athena illustration at its Figma box.
Positioned onbArt(
  String asset, {
  required double x,
  required double y,
  required double w,
  required double h,
  Alignment alignment = Alignment.center,
}) => figmaBox(
  x: x,
  y: y,
  w: w,
  h: h,
  child: ExcludeSemantics(
    child: Image.asset(
      asset,
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (context, error, stack) => const SizedBox.shrink(),
    ),
  ),
);

/// Room for a finger around a control that is lower than 44 in the design.
class OnbTapArea extends StatelessWidget {
  const OnbTapArea({
    required this.height,
    required this.onTap,
    required this.child,
    super.key,
  });

  /// The height of [child] in the design.
  final double height;
  final VoidCallback? onTap;
  final Widget child;

  static const double size = 44;

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: math.max(0, (size - height) / 2)),
      child: child,
    ),
  );
}

/// The gradient pill of "Let's Get Started", "Next" and "Start Budgeting".
class OnbGradientButton extends StatelessWidget {
  const OnbGradientButton({
    required this.label,
    required this.width,
    required this.height,
    required this.angle,
    required this.labelStyle,
    required this.onPressed,
    super.key,
    this.busy = false,
  });

  final String label;
  final double width;
  final double height;

  /// The CSS gradient angle from Figma (74.2 or 77.2 degrees).
  final double angle;
  final TextStyle labelStyle;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final radius = BorderRadius.circular(50);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: OnbTapArea(
        height: height,
        onTap: enabled ? onPressed : null,
        child: PressMotion(
          enabled: enabled,
          child: AnimatedOpacity(
            opacity: onPressed == null ? 0.5 : 1,
            duration: const Duration(milliseconds: 200),
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: cssLinearGradient(
                    degrees: angle,
                    size: Size(width, height),
                    colors: OnbSpec.cta(context),
                    stops: const [0.19434, 0.84843],
                  ),
                ),
                child: InkWell(
                  borderRadius: radius,
                  onTap: enabled ? onPressed : null,
                  child: Center(
                    child: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(label, style: labelStyle),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Skip Tour": the outlined pill under "Let's Get Started".
class OnbOutlineButton extends StatelessWidget {
  const OnbOutlineButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(50);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressMotion(
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: context.pick(Colors.black, AppColors.darkOutline),
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Center(
              child: Text(
                label,
                style: OnbSpec.text(
                  context,
                  20,
                  22,
                  weight: FontWeight.w600,
                  color: OnbSpec.ink(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The "NAME INPUT" box: 300 x 32, radius 10, black-at-50% outline.
class OnbNameField extends StatelessWidget {
  const OnbNameField({
    required this.controller,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final style = OnbSpec.text(context, 13, 15, color: OnbSpec.ink(context));
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.givenName],
      maxLength: 40,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      onSubmitted: onSubmitted,
      cursorColor: OnbSpec.ink(context),
      style: style,
      decoration: InputDecoration(
        hintText: AppStrings.enterNameHint,
        hintStyle: style.copyWith(color: OnbSpec.soft(context)),
        counterText: '',
        isDense: true,
        filled: true,
        fillColor: const Color.fromRGBO(235, 235, 235, 0.03),
        hoverColor: Colors.transparent,
        contentPadding: const EdgeInsets.fromLTRB(12, 8.5, 12, 8.5),
        border: _outline(context, 0.5),
        enabledBorder: _outline(context, 0.5),
        focusedBorder: _outline(context, 0.8),
      ),
    );
  }

  static OutlineInputBorder _outline(BuildContext context, double alpha) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: context.pick(
            Color.fromRGBO(0, 0, 0, alpha),
            alpha > 0.5 ? AppColors.darkAccent : AppColors.darkOutline,
          ),
        ),
      );
}

/// "Select Currency": 300 x 28, radius 5, a small down triangle at the end.
class OnbCurrencyField extends StatelessWidget {
  const OnbCurrencyField({
    required this.codes,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<String> codes;
  final String? selected;
  final ValueChanged<String> onSelected;

  static const double height = 28;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    // Under the box, not the tap area around it.
    final topLeft = box.localToGlobal(
      Offset(0, box.size.height - (OnbTapArea.size - height) / 2 + 4),
      ancestor: overlay,
    );
    final scale = box.getTransformTo(overlay).getMaxScaleOnAxis();
    final width = box.size.width * scale;
    final code = await showMenu<String>(
      context: context,
      color: context.pick(Colors.white, AppColors.darkCard),
      constraints: BoxConstraints.tightFor(width: width),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      position: RelativeRect.fromLTRB(
        topLeft.dx,
        topLeft.dy,
        overlay.size.width - topLeft.dx - width,
        0,
      ),
      items: [
        for (final c in codes)
          PopupMenuItem<String>(
            value: c,
            height: 44,
            child: Text(
              AppStrings.currencyLabel(c),
              style: OnbSpec.text(context, 13, 15, color: OnbSpec.ink(context)),
            ),
          ),
      ],
    );
    if (code != null) onSelected(code);
  }

  @override
  Widget build(BuildContext context) {
    final label = selected == null
        ? AppStrings.selectCurrency
        : AppStrings.currencyLabel(selected!);
    return Semantics(
      button: true,
      label: AppStrings.selectCurrency,
      value: selected == null ? null : AppStrings.currencyLabel(selected!),
      excludeSemantics: true,
      child: OnbTapArea(
        height: height,
        onTap: () => _open(context),
        child: Material(
          color: context.pick(Colors.white, AppColors.darkCard),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5),
            side: BorderSide(
              color: context.pick(
                const Color.fromRGBO(0, 0, 0, 0.2),
                AppColors.darkOutline,
              ),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(5),
            onTap: () => _open(context),
            child: Stack(
              children: [
                Positioned(
                  left: 9,
                  top: 6,
                  right: 24,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OnbSpec.text(
                      context,
                      12,
                      15,
                      color: selected == null
                          ? OnbSpec.soft(context)
                          : OnbSpec.ink(context),
                    ),
                  ),
                ),
                Positioned(
                  left: 281,
                  top: 11,
                  width: 8,
                  height: 6,
                  child: CustomPaint(
                    painter: _CaretPainter(
                      context.pick(
                        const Color.fromRGBO(0, 0, 0, 0.6),
                        AppColors.darkText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma "Polygon 1" turned upside down: black at 60%.
class _CaretPainter extends CustomPainter {
  const _CaretPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * 0.067;
    final top = size.height * 0.25;
    final path = Path()
      ..moveTo(inset, top)
      ..lineTo(size.width - inset, top)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CaretPainter oldDelegate) => oldDelegate.color != color;
}
