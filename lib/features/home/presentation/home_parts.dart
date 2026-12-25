import 'package:athena/core/theme/athena_tokens.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/figma_canvas.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';

/// Values from the Figma frame "Home/Landing Page Private" (node 144:3110).
/// Inter in Figma's lower cards; DM Sans here, the app font.
abstract final class HomeSpec {
  static Color ink(BuildContext c) =>
      c.pick(const Color(0xFF1A1D20), AppColors.darkText);
  static Color muted(BuildContext c) => c.fade(0x63); // black 39%
  static Color card(BuildContext c) => c.pick(Colors.white, AppColors.darkCard);
  static Color cardBorder(BuildContext c) =>
      c.pick(const Color(0xFFE5E9F0), AppColors.darkBorder);
  static Color chip(BuildContext c) =>
      c.pick(const Color(0xFFF4F7FC), AppColors.darkTrack);
  static Color green(BuildContext c) =>
      c.pick(const Color(0xFF27AE60), AppColors.darkSuccess);
  static Color red(BuildContext c) =>
      c.pick(const Color(0xFFF93E35), AppColors.darkDanger);
  static Color link(BuildContext c) =>
      c.pick(const Color(0xFF4C70FF), const Color(0xFF9DB1FF));
  static Color track(BuildContext c) =>
      c.pick(const Color(0xFFF0F2F5), AppColors.darkTrack);

  /// The brand blue as a fill, the same in both modes. For blue text and
  /// icons on a card or page use [accent].
  static const Color blue = Color(0xFF5B7ABB);
  static const Color headerEnd = Color(0xFF8CBAD6);
  static Color accent(BuildContext c) => c.pick(blue, AppColors.darkAccent);

  /// The blue headers and sheets, left to right.
  static List<Color> header(BuildContext c) => c.isDark
      ? const [AppColors.darkHeaderStart, AppColors.darkHeaderEnd]
      : const [blue, headerEnd];

  /// On a header, so the same in both modes.
  static const Color balanceLabel = Color(0xFFE2EBF4);

  /// The page: #C1DBF4 then #5D7CBC from 88% down, both at 26% over white.
  static Color pageTop(BuildContext c) =>
      c.pick(const Color(0xFFEFF6FC), AppColors.darkBottom);
  static Color pageBottom(BuildContext c) =>
      c.pick(const Color(0xFFD5DDEE), AppColors.darkDeep);

  /// DM Sans "normal" line height (hhea ascender 992 + descender 310).
  static const double normalHeight = 1.302;

  /// App text at Figma's size, in [ink] unless given a [color].
  static TextStyle text(
    BuildContext context,
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    FontStyle style = FontStyle.normal,
    double height = normalHeight,
  }) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: size,
    height: height,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: weight,
    fontStyle: style,
    color: color ?? ink(context),
  );
}

/// A CSS box-shadow. CSS blurs with sigma = blur / 2; Flutter's BoxShadow
/// takes a radius it converts with sigma = radius * 0.57735 + 0.5.
BoxShadow cssShadow(double x, double y, double blur, Color color) => BoxShadow(
  color: color,
  offset: Offset(x, y),
  blurRadius: math.max(0, (blur / 2 - 0.5) / 0.57735),
);

/// Counts a money amount up from zero when it first appears.
class CountUpMoney extends StatelessWidget {
  const CountUpMoney({
    required this.value,
    required this.currency,
    required this.style,
    super.key,
    this.prefix = '',
    this.showFraction = true,
  });

  final Money value;
  final Currency currency;
  final TextStyle style;
  final String prefix;
  final bool showFraction;

  @override
  Widget build(BuildContext context) {
    String label(int minor) =>
        '$prefix${Money(minor).format(currency, showFraction: showFraction)}';
    if (Motion.reduced(context)) return Text(label(value.minor), style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.minor.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        label(v.round()),
        style: style,
        // Read out the final value, not every frame.
        semanticsLabel: label(value.minor),
      ),
    );
  }
}

/// The round "partner" button at the top right (40 x 40).
class HomePartnerButton extends StatelessWidget {
  const HomePartnerButton({
    required this.onPressed,
    super.key,
    this.fillOpacity = 0.48,
    this.shadowY = 5,
    this.icon = 'assets/home/partner_icon.png',
  });

  /// Home and Wallet show "following"; Statistics shows two people.
  final String icon;

  final VoidCallback onPressed;

  /// Home fills it at 48%; Wallet's copy at 82%.
  final double fillOpacity;

  /// Home drops the shadow 5 px; Wallet's copy 1 px.
  final double shadowY;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.yourPartner,
      child: PressMotion(
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Figma draws this layer turned 180 degrees, so the gradient
              // runs light to dark from left to right.
              gradient: LinearGradient(
                colors: [
                  HomeSpec.headerEnd.withValues(alpha: fillOpacity),
                  HomeSpec.blue.withValues(alpha: fillOpacity),
                ],
              ),
              border: Border.all(color: const Color(0xBFF3F3F3)),
              boxShadow: [cssShadow(-2, shadowY, 8, const Color(0x40000000))],
            ),
            padding: const EdgeInsets.all(13), // 15 px icon inside the border
            child: Image.asset(icon, excludeFromSemantics: true),
          ),
        ),
      ),
    );
  }
}

/// The frosted Total Balance card on the header (349 x 165).
class HomeBalanceCard extends StatelessWidget {
  const HomeBalanceCard({
    required this.total,
    required this.currency,
    super.key,
  });

  final Money total;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        // CSS backdrop-blur 6px.
        filter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          padding: const EdgeInsets.fromLTRB(23, 23, 22, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.totalBalance,
                style: HomeSpec.text(
                  context,
                  14,
                  weight: FontWeight.w500,
                  color: HomeSpec.balanceLabel,
                ),
              ),
              const SizedBox(height: 7.8),
              SizedBox(
                // Up to Athena's hair; longer amounts shrink to fit.
                width: 176,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Bone(
                    width: 168,
                    radius: 8,
                    onHeader: true,
                    child: CountUpMoney(
                      value: total,
                      currency: currency,
                      style: HomeSpec.text(
                        context,
                        32,
                        weight: FontWeight.w800,
                        color: total.isNegative
                            ? const Color(0xFFFFD2CF)
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8.3),
              Bone(
                onHeader: true,
                child: Text(
                  currency.name,
                  style: HomeSpec.text(
                    context,
                    12,
                    weight: FontWeight.w600,
                    color: HomeSpec.balanceLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Athena's words on the balance card, with a tail toward her on the right.
class HomeAthenaBubble extends StatelessWidget {
  const HomeAthenaBubble(this.text, {super.key});

  final String text;

  static const double _tail = 7;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubblePainter(
        context.pick(Colors.white, const Color(0xFFE8EEFB)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 8 + _tail, 5),
        child: Align(
          alignment: Alignment.centerLeft,
          // There is room for two lines only, so the size stays put and
          // anything longer shrinks to fit.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 178 - 18 - _tail,
              child: Text(
                text,
                textScaler: TextScaler.noScaling,
                style: HomeSpec.text(
                  context,
                  11.5,
                  weight: FontWeight.w600,
                  color: AppColors.navy,
                ).copyWith(height: 1.32),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final right = size.width - HomeAthenaBubble._tail;
    final middle = size.height / 2;
    canvas.drawPath(
      Path()
        ..addRRect(
          RRect.fromLTRBR(0, 0, right, size.height, const Radius.circular(13)),
        )
        ..moveTo(right - 1, middle - 7)
        ..lineTo(size.width, middle)
        ..lineTo(right - 1, middle + 7)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.color != color;
}

/// The round + button that opens Add (56 x 56).
class HomeAddButton extends StatelessWidget {
  const HomeAddButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.addEntry,
      child: PressMotion(
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Turned 180 degrees in Figma: light on the left.
              gradient: const LinearGradient(
                colors: [HomeSpec.headerEnd, HomeSpec.blue],
              ),
              boxShadow: [cssShadow(-2, 5, 4, const Color(0x40000000))],
            ),
            child: const CustomPaint(painter: _PlusPainter()),
          ),
        ),
      ),
    );
  }
}

/// Figma's "plus" icon: two white strokes, 3 px wide with round caps, in a
/// 24 px box centered on the button.
class _PlusPainter extends CustomPainter {
  const _PlusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    const half = 7.0008; // 4.9992 .. 19.0008 in a 24 px box
    canvas
      ..drawLine(c.translate(-half, 0), c.translate(half, 0), p)
      ..drawLine(c.translate(0, -half), c.translate(0, half), p);
  }

  @override
  bool shouldRepaint(_PlusPainter oldDelegate) => false;
}

/// One of the INCOME / EXPENSES / BALANCE cards (113 x 71).
class HomeStatCard extends StatelessWidget {
  const HomeStatCard({
    required this.label,
    required this.amount,
    required this.currency,
    required this.color,
    super.key,
  });

  final String label;
  final Money amount;
  final Currency currency;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 113,
      height: 71,
      decoration: BoxDecoration(
        color: context.pick(const Color(0xA3FFFFFF), AppColors.darkCard),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      padding: const EdgeInsets.fromLTRB(9, 12, 5, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            style: HomeSpec.text(
              context,
              10,
              weight: FontWeight.w600,
              color: HomeSpec.muted(context),
            ),
          ),
          const SizedBox(height: 4),
          // Figma sizes these 15 to 18 px so each fits its card; scale
          // down from 18 the same way.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Bone(
              width: 68,
              child: CountUpMoney(
                value: amount,
                currency: currency,
                style: HomeSpec.text(
                  context,
                  18,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Savings shortcut (195 x 127).
class HomeSavingsCard extends StatelessWidget {
  const HomeSavingsCard({required this.onPressed, super.key});

  final VoidCallback onPressed;

  static const Size size = Size(195, 127);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${AppStrings.savings}. ${AppStrings.viewYourGoals}',
      excludeSemantics: true,
      child: PressMotion(
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.pick(
                  const Color(0x21000000),
                  const Color(0x26FFFFFF),
                ),
              ),
              boxShadow: [cssShadow(0, 1, 4, const Color(0x40000000))],
              gradient: cssLinearGradient(
                degrees: 121.80726265285399,
                size: size,
                colors: context.isDark
                    ? const [AppColors.darkCtaStart, AppColors.darkCtaEnd]
                    : const [Color(0xCC5B7ABB), Color(0xCC9CE4BE)],
                stops: const [0.35614, 0.87763],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 15,
                  top: 11,
                  child: Text(
                    AppStrings.savings,
                    style: HomeSpec.text(
                      context,
                      20,
                      weight: FontWeight.w800,
                      color: const Color(0xDBFFFFFF),
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 36,
                  width: 93,
                  child: Text(
                    AppStrings.viewYourGoals,
                    textAlign: TextAlign.center,
                    style: HomeSpec.text(
                      context,
                      8,
                      style: FontStyle.italic,
                      color: const Color(0xD6FFFFFF),
                    ),
                  ),
                ),
                Positioned(
                  left: 118,
                  top: 50,
                  width: 60,
                  height: 60,
                  child: FloatMotion.float(
                    amplitude: 3,
                    child: Image.asset(
                      'assets/home/sack_dollar.png',
                      excludeFromSemantics: true,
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

/// The Payment Due card (145 x 127): the next unpaid bill and Pay Now.
class HomePaymentDueCard extends StatelessWidget {
  const HomePaymentDueCard({
    required this.due,
    required this.onPressed,
    super.key,
  });

  final PaymentDue? due;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final item = due?.item;
    // Until the bills load, whether this pays or adds one is not known.
    final loading = SkeletonScope.showing(context);
    final dateColor = due?.isOverdue ?? false
        ? HomeSpec.red(context)
        : context.fade(0xDB);
    return Container(
      width: 145,
      height: 127,
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.pick(const Color(0x1A000000), AppColors.darkBorder),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 14,
            top: 15,
            child: Text(
              due?.isOverdue ?? false
                  ? AppStrings.overdue
                  : AppStrings.paymentDue,
              style: HomeSpec.text(
                context,
                6,
                weight: FontWeight.w800,
                color: dateColor,
              ),
            ),
          ),
          if (item != null)
            Positioned(
              left: 98,
              top: 15,
              width: 41,
              child: Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HomeSpec.text(
                  context,
                  6,
                  weight: FontWeight.w500,
                  color: context.fade(0x80),
                ),
              ),
            ),
          Positioned(
            left: 12,
            top: 25,
            width: 121,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Bone(
                width: 86,
                child: Text(
                  item == null
                      ? AppStrings.nothingDue
                      : AppStrings.dayMonth(item.dueDate),
                  maxLines: 1,
                  style: HomeSpec.text(
                    context,
                    20,
                    weight: FontWeight.w800,
                    color: dateColor,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 9,
            top: 82,
            width: 124,
            height: 25,
            child: PressMotion(
              child: Semantics(
                button: true,
                child: GestureDetector(
                  onTap: loading ? null : onPressed,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.pick(
                        AppColors.navy,
                        AppColors.darkHeaderEnd,
                      ),
                      borderRadius: BorderRadius.circular(50),
                      border: Border.all(
                        color: context.pick(
                          const Color(0x33000000),
                          const Color(0x33FFFFFF),
                        ),
                        width: 0.5,
                      ),
                      boxShadow: [
                        cssShadow(0, 1, 1.8, const Color(0x40000000)),
                      ],
                    ),
                    child: Bone(
                      onHeader: true,
                      child: Text(
                        item == null ? AppStrings.addBill : AppStrings.payNow,
                        style: HomeSpec.text(
                          context,
                          12,
                          weight: FontWeight.w600,
                          color: Colors.white,
                          height: 22 / 12,
                        ),
                      ),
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

/// The Monthly Spending card (348 wide).
class HomeSpendingCard extends StatelessWidget {
  const HomeSpendingCard({
    required this.summary,
    required this.currency,
    required this.categoryNames,
    super.key,
  });

  final HomeSummary summary;
  final Currency currency;
  final Map<String, String> categoryNames;

  @override
  Widget build(BuildContext context) {
    final cats = summary.categories;
    final progress = summary.progress;
    final loading = SkeletonScope.showing(context);
    return Container(
      width: 348,
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.monthlySpending,
                      style: HomeSpec.text(
                        context,
                        16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.distribution,
                      style: HomeSpec.text(
                        context,
                        10,
                        color: HomeSpec.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: HomeSpec.chip(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  AppStrings.thisMonth,
                  style: HomeSpec.text(
                    context,
                    10,
                    weight: FontWeight.w600,
                    color: HomeSpec.accent(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              HomeDonut(
                categories: cats,
                center: summary.monthSpent.format(
                  currency,
                  showFraction: false,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    if (loading)
                      for (var i = 0; i < AppColors.categories.length; i++) ...[
                        if (i > 0) const SizedBox(height: 7),
                        LegendBone(index: i, height: 12),
                      ]
                    else
                      for (var i = 0; i < cats.length; i++) ...[
                        if (i > 0) const SizedBox(height: 7),
                        EntranceMotion(
                          delay: Duration(milliseconds: 200 + 50 * i),
                          offsetY: 0,
                          child: _LegendLine(
                            color: AppColors
                                .categories[i % AppColors.categories.length],
                            label:
                                categoryNames[cats[i].categoryId] ??
                                cats[i].categoryId,
                            percent: displayPercent(cats[i].shareBps),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _ProgressTrack(fillBps: progress.fillBps),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Bone(
                    width: 38,
                    child: Text(
                      progress.spent.format(currency, showFraction: false),
                      style: HomeSpec.text(
                        context,
                        9,
                        color: HomeSpec.muted(context),
                      ),
                    ),
                  ),
                ),
              ),
              Bone(
                width: 58,
                align: Alignment.centerRight,
                child: Text(
                  AppStrings.totalOf(
                    progress.total.format(currency, showFraction: false),
                  ),
                  style: HomeSpec.text(context, 9, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A chart legend line that has not loaded: dot, name and percent.
class LegendBone extends StatelessWidget {
  const LegendBone({required this.index, required this.height, super.key});

  final int index;
  final double height;

  /// Names of uneven length, so it reads as a list and not a block.
  static const _widths = [74.0, 58.0, 84.0, 52.0, 66.0, 78.0, 48.0];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(
      children: [
        const Bone(
          solid: true,
          radius: 4,
          child: SizedBox(width: 8, height: 8),
        ),
        const SizedBox(width: 6),
        Bone(
          solid: true,
          child: SizedBox(width: _widths[index % _widths.length], height: 7),
        ),
        const Spacer(),
        const Bone(solid: true, child: SizedBox(width: 20, height: 7)),
      ],
    ),
  );
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({
    required this.color,
    required this.label,
    required this.percent,
  });

  final Color color;
  final String label;
  final String percent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HomeSpec.text(context, 9),
          ),
        ),
        Text(
          percent,
          style: HomeSpec.text(context, 9, weight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// The 6 px track under the chart. The fill grows in when it appears.
class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({required this.fillBps});

  final int fillBps;

  @override
  Widget build(BuildContext context) {
    final target = (fillBps / kBpsFull).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Container(
        height: 6,
        color: HomeSpec.track(context),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target),
          duration: Motion.reduced(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: const ColoredBox(color: Color(0xFFFF6B35)),
          ),
        ),
      ),
    );
  }
}

/// The 140 px ring chart: a 1 px gray outline, a white 98 px center with
/// its own outline, and the category slices between them. The slices
/// sweep in clockwise from the top when the card appears.
class HomeDonut extends StatelessWidget {
  const HomeDonut({required this.categories, required this.center, super.key});

  final List<CategoryTotal> categories;
  final String center;

  @override
  Widget build(BuildContext context) {
    final shares = [for (final c in categories) c.shareBps];
    final loading = SkeletonScope.showing(context);
    return SizedBox(
      width: 140,
      height: 140,
      child: TweenAnimationBuilder<double>(
        // Sweeps in again once there are slices to show.
        key: ValueKey(loading),
        tween: Tween(begin: 0, end: 1),
        duration: Motion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 1100),
        curve: Curves.easeInOutCubic,
        builder: (context, t, child) => CustomPaint(
          painter: _DonutPainter(
            shares: shares,
            progress: t,
            hole: HomeSpec.card(context),
          ),
          child: child,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The ring's 21 px, inside its outline.
            const Bone.ring(inset: 0.5, thickness: 20),
            // Figma sits the label 2.5 px above the ring's center.
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Center(
                child: SizedBox(
                  width: 84,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Bone(
                          width: 48,
                          align: Alignment.center,
                          child: Text(
                            center,
                            maxLines: 1,
                            style: HomeSpec.text(
                              context,
                              13,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.totalSpentThisMonth,
                        textAlign: TextAlign.center,
                        style: HomeSpec.text(
                          context,
                          7.5,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.shares,
    required this.progress,
    required this.hole,
  });

  /// The card behind, showing through the middle.
  final Color hole;

  final List<int> shares;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const outer = 70.0;
    const inner = 49.0;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x26000000);

    // Slices in the 21 px ring.
    const ringMid = (outer + inner) / 2;
    final rect = Rect.fromCircle(center: c, radius: ringMid - 0.25);
    final slice = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outer - inner - 0.5;
    var start = -math.pi / 2;
    final limit = start + 2 * math.pi * progress;
    for (var i = 0; i < shares.length; i++) {
      if (shares[i] <= 0) continue;
      final sweep = 2 * math.pi * shares[i] / kBpsFull;
      final end = math.min(start + sweep, limit);
      if (end > start) {
        slice.color = AppColors.categories[i % AppColors.categories.length];
        canvas.drawArc(rect, start, end - start, false, slice);
      }
      start += sweep;
    }

    canvas
      ..drawCircle(c, outer - 0.5, outline)
      ..drawCircle(c, inner, Paint()..color = hole)
      ..drawCircle(c, inner - 0.5, outline);
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.shares != shares || old.hole != hole;
}

/// The Recent Transactions card (348 wide).
class HomeRecentCard extends StatelessWidget {
  const HomeRecentCard({
    required this.rows,
    required this.currency,
    required this.categoryNames,
    required this.expanded,
    required this.canExpand,
    required this.onToggle,
    super.key,
  });

  final List<TransactionRow> rows;
  final Currency currency;
  final Map<String, String> categoryNames;
  final bool expanded;
  final bool canExpand;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final loading = SkeletonScope.showing(context);
    return Container(
      width: 348,
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 30),
      child: GrowMotion(
        duration: const Duration(milliseconds: 280),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.recentTransactions,
                    style: HomeSpec.text(context, 16, weight: FontWeight.w700),
                  ),
                ),
                if (canExpand) _ExpandLink(expanded: expanded, onTap: onToggle),
              ],
            ),
            const SizedBox(height: 14),
            if (loading)
              const _TransactionBone()
            else if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text(
                  AppStrings.nothingYet,
                  style: HomeSpec.text(
                    context,
                    10,
                    color: HomeSpec.muted(context),
                  ),
                ),
              ),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              EntranceMotion(
                delay: Duration(milliseconds: 40 * i),
                offsetY: 6,
                child: _TransactionLine(
                  row: rows[i],
                  name:
                      categoryNames[rows[i].entry.categoryId] ??
                      rows[i].entry.categoryId,
                  currency: currency,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExpandLink extends StatelessWidget {
  const _ExpandLink({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: expanded,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                expanded ? AppStrings.showLess : AppStrings.expand,
                style: HomeSpec.text(
                  context,
                  10,
                  color: HomeSpec.link(context),
                ),
              ),
              const SizedBox(width: 6.5),
              AnimatedRotation(
                turns: expanded ? -0.25 : 0,
                duration: const Duration(milliseconds: 200),
                child: CustomPaint(
                  size: const Size(12.5, 7.4),
                  painter: _ArrowPainter(context.fade(0xFF)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma's "Arrow 1": a 12 px line with an open arrow head.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final y = size.height / 2;
    canvas
      ..drawLine(Offset(0, y), Offset(size.width - 0.5, y), p)
      ..drawPath(
        Path()
          ..moveTo(size.width - 3.7, y - 3.2)
          ..lineTo(size.width - 0.5, y)
          ..lineTo(size.width - 3.7, y + 3.2),
        p,
      );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.color != color;
}

/// A transaction that has not loaded, the height of a real one.
class _TransactionBone extends StatelessWidget {
  const _TransactionBone();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 29,
    child: Padding(
      padding: EdgeInsets.only(left: 2, right: 15),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Bone(solid: true, child: SizedBox(width: 96, height: 9)),
                Bone(solid: true, child: SizedBox(width: 128, height: 7)),
              ],
            ),
          ),
          Bone(solid: true, child: SizedBox(width: 52, height: 9)),
        ],
      ),
    ),
  );
}

class _TransactionLine extends StatelessWidget {
  const _TransactionLine({
    required this.row,
    required this.name,
    required this.currency,
  });

  final TransactionRow row;
  final String name;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final e = row.entry;
    // Figma: "₱ 650.00", a space after the symbol.
    final amount =
        '${row.isExpense ? '' : '+'}${currency.symbol} '
        '${e.amount.format(currency, showSymbol: false)}';
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HomeSpec.text(
                    context,
                    12,
                    weight: FontWeight.w800,
                    color: context.fade(0x80),
                  ),
                ),
                Text(
                  AppStrings.transactionWhen(e.date, e.createdAt?.toLocal()),
                  style: HomeSpec.text(
                    context,
                    10,
                    color: HomeSpec.muted(context),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              amount,
              style: HomeSpec.text(
                context,
                12,
                weight: FontWeight.w800,
                color: row.isExpense
                    ? context.fade(0xA6)
                    : HomeSpec.green(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
