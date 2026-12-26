import 'package:athena/core/theme/athena_tokens.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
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

  /// Figma's black at 39% is too faint to read; 60% gives 5.7 on white.
  static Color muted(BuildContext c) => c.fade(0x99);
  static Color card(BuildContext c) => c.pick(Colors.white, AppColors.darkCard);
  static Color cardBorder(BuildContext c) =>
      c.pick(const Color(0xFFE5E9F0), AppColors.darkBorder);
  static Color chip(BuildContext c) =>
      c.pick(const Color(0xFFF4F7FC), AppColors.darkTrack);
  static Color green(BuildContext c) =>
      c.pick(const Color(0xFF1B7F45), AppColors.darkSuccess);
  static Color red(BuildContext c) =>
      c.pick(const Color(0xFFD92D20), AppColors.darkDanger);
  static Color amber(BuildContext c) =>
      c.pick(const Color(0xFF9A5B00), AppColors.warning);

  /// What is left of a budget: green, amber when it is nearly used, red when
  /// it is over.
  static Color budget(BuildContext c, BudgetStatus s) => switch (s) {
    BudgetStatus.overspending => red(c),
    BudgetStatus.gettingClose => amber(c),
    BudgetStatus.onTrack => green(c),
    BudgetStatus.noBudget => link(c),
  };
  static Color link(BuildContext c) =>
      c.pick(const Color(0xFF3557DB), const Color(0xFF9DB1FF));
  static Color track(BuildContext c) =>
      c.pick(const Color(0xFFF0F2F5), AppColors.darkTrack);

  /// The brand blue as a fill, the same in both modes. For blue text and
  /// icons on a card or page use [accent]. A little deeper than Figma's
  /// #5B7ABB to #8CBAD6, so the white text on it can be read.
  static const Color blue = AppColors.primary;
  static const Color headerEnd = AppColors.headerEnd;
  static Color accent(BuildContext c) => c.pick(blue, AppColors.darkAccent);

  /// The blue headers and sheets, left to right.
  static List<Color> header(BuildContext c) => c.isDark
      ? const [AppColors.darkHeaderStart, AppColors.darkHeaderEnd]
      : const [blue, headerEnd];

  /// On a header, so the same in both modes.
  static const Color balanceLabel = Colors.white;

  /// The page: #C1DBF4 then #5D7CBC from 88% down, both at 26% over white.
  static Color pageTop(BuildContext c) =>
      c.pick(const Color(0xFFEFF6FC), AppColors.darkBottom);
  static Color pageBottom(BuildContext c) =>
      c.pick(const Color(0xFFD5DDEE), AppColors.darkDeep);

  /// The colour of the category at [i] in the full list, on every screen.
  static Color category(int i) =>
      AppColors.categories[i % AppColors.categories.length];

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

/// How the phone's text size setting changes a layout.
abstract final class TextRoom {
  /// Cards that sit side by side go under each other from here up.
  static bool stacked(BuildContext c) =>
      MediaQuery.textScalerOf(c).scale(100) > 134;

  /// The extra height one line of [size] text takes at the phone's setting.
  static double extra(BuildContext c, double size) => math.max(
    0,
    (MediaQuery.textScalerOf(c).scale(size) - size) * HomeSpec.normalHeight,
  );
}

/// A transaction that opens to be changed. Your partner's have no [onTap]
/// and stay plain.
class EntryTap extends StatelessWidget {
  const EntryTap({required this.child, super.key, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: AppStrings.editEntryHint,
        child: PressMotion(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// An amount at the end of a row: on one line and never cut off, so a long
/// one gets smaller past [maxWidth] and leaves the name its room.
class FitAmount extends StatelessWidget {
  const FitAmount({required this.maxWidth, required this.child, super.key});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: child,
    ),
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

  /// The 40 px circle sits this far inside its tap area of 44.
  static const double margin = 2;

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
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.all(margin),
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
    this.note,
  });

  final Money total;
  final Currency currency;

  /// What was saved last month, or what joins the total next.
  final String? note;

  /// The height [note] takes at the phone's text size.
  static double noteHeight(BuildContext c, String? note) =>
      note == null ? 0 : 22 + TextRoom.extra(c, 12);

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
              SizedBox(
                width: 166,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppStrings.totalBalance,
                    style: HomeSpec.text(
                      context,
                      14,
                      weight: FontWeight.w700,
                      color: HomeSpec.balanceLabel,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 7.8),
              SizedBox(
                // Up to Athena's hair; longer amounts shrink to fit. It is
                // large already, so it keeps its height at every text size.
                width: 176,
                height: 42,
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
                    weight: FontWeight.w700,
                    color: HomeSpec.balanceLabel,
                  ),
                ),
              ),
              if (note case final note?) ...[
                const SizedBox(height: 3),
                SizedBox(
                  // As wide as the amount, clear of Athena.
                  width: 170,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Bone(
                      width: 128,
                      onHeader: true,
                      child: SavingsNote(note),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Saved ₱3,200 last month", under a total balance.
class SavingsNote extends StatelessWidget {
  const SavingsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    style: HomeSpec.text(
      context,
      12,
      weight: FontWeight.w500,
      color: HomeSpec.balanceLabel,
    ),
  );
}

/// Athena's words on the balance card, with a tail toward her on the right.
class HomeAthenaBubble extends StatelessWidget {
  const HomeAthenaBubble(this.text, {super.key});

  final String text;

  static const double width = 178;
  static const double _tail = 7;
  static const double _textWidth = width - 18 - _tail;

  static TextStyle _style(BuildContext context) => HomeSpec.text(
    context,
    11.5,
    weight: FontWeight.w600,
    color: AppColors.navy,
  ).copyWith(height: 1.32);

  /// How tall [text] makes it at the phone's text size: 42 for two lines.
  static double heightFor(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _style(context)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: _textWidth);
    final height = painter.height + 11;
    painter.dispose();
    return math.max(42, height);
  }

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
          child: SizedBox(
            width: _textWidth,
            child: Text(text, style: _style(context)),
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

/// One of the INCOME / EXPENSES / BALANCE cards (113 x 84): the figure for
/// the budget's day, week or month, and a line about it. With larger text the
/// three go under each other, so each is as wide as the screen.
class HomeStatCard extends StatelessWidget {
  const HomeStatCard({
    required this.label,
    required this.amount,
    required this.detail,
    required this.currency,
    required this.color,
    super.key,
    this.empty = '',
    this.onTap,
    this.hint,
  });

  final String label;

  /// "Ends 31 Dec", "Last today, 7:08pm", "of ₱290 today".
  final String detail;

  /// Null shows [empty] in its place.
  final Money? amount;
  final String empty;
  final Currency currency;
  final Color color;

  /// Makes it a button, with a small pencil. [hint] says what it does.
  final VoidCallback? onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final wide = TextRoom.stacked(context);
    Widget fit(Widget child) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: child,
    );
    final title = Text(
      label,
      maxLines: 1,
      style: HomeSpec.text(
        context,
        11,
        weight: FontWeight.w600,
        color: HomeSpec.muted(context),
      ),
    );
    // Figma sizes these 15 to 18 px so each fits its card; scale down from
    // 18 the same way.
    final figure = Bone(
      width: 68,
      child: switch (amount) {
        final amount? => CountUpMoney(
          value: amount,
          currency: currency,
          style: HomeSpec.text(
            context,
            18,
            weight: FontWeight.w600,
            color: color,
          ),
        ),
        null => Text(
          empty,
          style: HomeSpec.text(
            context,
            18,
            weight: FontWeight.w600,
            color: color,
          ),
        ),
      },
    );
    final note = Bone(
      width: 60,
      child: Text(
        detail,
        maxLines: 1,
        style: HomeSpec.text(
          context,
          11,
          weight: FontWeight.w500,
          color: HomeSpec.muted(context),
        ),
      ),
    );
    final card = Container(
      width: wide ? 349 : 113,
      constraints: const BoxConstraints(minHeight: 84),
      decoration: BoxDecoration(
        color: context.pick(const Color(0xA3FFFFFF), AppColors.darkCard),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      padding: wide
          ? const EdgeInsets.fromLTRB(16, 10, 16, 10)
          : const EdgeInsets.fromLTRB(9, 11, 5, 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onTap == null)
            fit(title)
          else
            Row(
              children: [
                Expanded(child: fit(title)),
                Icon(
                  Icons.edit_outlined,
                  size: 13,
                  color: HomeSpec.muted(context),
                ),
                const SizedBox(width: 4),
              ],
            ),
          SizedBox(height: wide ? 0 : 4),
          fit(figure),
          SizedBox(height: wide ? 0 : 3),
          fit(note),
        ],
      ),
    );
    if (onTap == null) return card;
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: hint,
        child: PressMotion(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: card,
          ),
        ),
      ),
    );
  }
}

/// The three stat cards: across, or under each other with larger text.
class HomeStatCards extends StatelessWidget {
  const HomeStatCards({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final stacked = TextRoom.stacked(context);
    return Flex(
      direction: stacked ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox.square(dimension: 5),
          children[i],
        ],
      ],
    );
  }
}

/// Savings and Payment Due: side by side at the same height, or under each
/// other with larger text.
class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({
    required this.savings,
    required this.paymentDue,
    super.key,
  });

  final Widget savings;
  final Widget paymentDue;

  @override
  Widget build(BuildContext context) {
    if (TextRoom.stacked(context)) {
      return SizedBox(
        width: 348,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [savings, const SizedBox(height: 8), paymentDue],
        ),
      );
    }
    return IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: HomeSavingsCard.size.width, child: savings),
          const SizedBox(width: 8),
          SizedBox(width: 145, child: paymentDue),
        ],
      ),
    );
  }
}

/// The Savings shortcut (195 x 127 or larger).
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
            constraints: BoxConstraints(minHeight: size.height),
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
                    : const [HomeSpec.blue, Color(0xCC9CE4BE)],
                // The green starts past the words, which need the blue
                // behind them to be read.
                stops: const [0.58, 1],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: 16,
                  // Under the words, with room to float.
                  bottom: 11,
                  width: 56,
                  height: 56,
                  child: FloatMotion.float(
                    amplitude: 3,
                    child: Image.asset(
                      'assets/home/sack_dollar.png',
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    15,
                    11,
                    TextRoom.stacked(context) ? 92 : 12,
                    12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.savings,
                        style: HomeSpec.text(
                          context,
                          20,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        AppStrings.viewYourGoals,
                        style: HomeSpec.text(
                          context,
                          11,
                          weight: FontWeight.w500,
                          style: FontStyle.italic,
                          color: Colors.white,
                        ),
                      ),
                    ],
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

/// The Payment Due card (145 x 127 or larger): the next unpaid bill and
/// Pay Now.
class HomePaymentDueCard extends StatelessWidget {
  const HomePaymentDueCard({
    required this.due,
    required this.currency,
    required this.onPressed,
    super.key,
  });

  final PaymentDue? due;
  final Currency currency;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final item = due?.item;
    // Until the bills load, whether this pays or adds one is not known.
    final loading = SkeletonScope.showing(context);
    final overdue = due?.isOverdue ?? false;
    final dateColor = overdue ? HomeSpec.red(context) : context.fade(0xDB);
    return Container(
      constraints: const BoxConstraints(minHeight: 127),
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.pick(const Color(0x1A000000), AppColors.darkBorder),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            overdue ? AppStrings.overdue : AppStrings.paymentDue,
            style: HomeSpec.text(
              context,
              11,
              weight: FontWeight.w800,
              color: dateColor,
            ),
          ),
          FittedBox(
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
          // The bill's name; its line stays when there is none, so the
          // card keeps its shape.
          Text(
            item?.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HomeSpec.text(
              context,
              12,
              weight: FontWeight.w500,
              color: HomeSpec.muted(context),
            ),
          ),
          if (item != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                item.amount.format(currency),
                style: HomeSpec.text(context, 14, weight: FontWeight.w800),
              ),
            ),
          PressMotion(
            child: Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: loading ? null : onPressed,
                child: Container(
                  // The 30 px button in a tap area of 44.
                  margin: const EdgeInsets.symmetric(vertical: 7),
                  alignment: Alignment.center,
                  constraints: const BoxConstraints(minHeight: 30),
                  padding: const EdgeInsets.symmetric(vertical: 5),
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
                    boxShadow: [cssShadow(0, 1, 1.8, const Color(0x40000000))],
                  ),
                  child: Bone(
                    onHeader: true,
                    child: Text(
                      item == null ? AppStrings.addBill : AppStrings.viewBill,
                      style: HomeSpec.text(
                        context,
                        13,
                        weight: FontWeight.w600,
                        color: Colors.white,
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
                        12,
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
                    11,
                    weight: FontWeight.w600,
                    color: HomeSpec.accent(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ChartAndLegend(
            chart: HomeDonut(
              categories: cats,
              center: summary.monthSpent.format(currency, showFraction: false),
            ),
            legend: [
              if (loading)
                for (var i = 0; i < AppColors.categories.length; i++)
                  LegendBone(index: i, height: 16)
              else if (!summary.monthSpent.isPositive)
                const NothingSpent()
              else
                for (var i = 0; i < cats.length; i++)
                  if (cats[i].shareBps > 0)
                    EntranceMotion(
                      delay: Duration(milliseconds: 200 + 50 * i),
                      offsetY: 0,
                      child: _LegendLine(
                        color: HomeSpec.category(i),
                        label:
                            categoryNames[cats[i].categoryId] ??
                            cats[i].categoryId,
                        percent: displayPercent(cats[i].shareBps),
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
                        12,
                        color: HomeSpec.muted(context),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FitAmount(
                maxWidth: 180,
                child: Bone(
                  width: 58,
                  align: Alignment.centerRight,
                  child: Text(
                    AppStrings.barEnd(
                      progress.total.format(currency, showFraction: false),
                      progress.source,
                    ),
                    style: HomeSpec.text(context, 12, weight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The ring beside its legend, or above it with larger text, when the ring
/// and the figure in it grow too.
class ChartAndLegend extends StatelessWidget {
  const ChartAndLegend({required this.chart, required this.legend, super.key});

  final Widget chart;
  final List<Widget> legend;

  @override
  Widget build(BuildContext context) {
    final lines = Column(
      children: [
        for (var i = 0; i < legend.length; i++) ...[
          if (i > 0) const SizedBox(height: 5),
          legend[i],
        ],
      ],
    );
    if (TextRoom.stacked(context)) {
      return Column(
        children: [
          SizedBox.square(dimension: 210, child: FittedBox(child: chart)),
          const SizedBox(height: 14),
          lines,
        ],
      );
    }
    return Row(
      children: [
        chart,
        const SizedBox(width: 16),
        Expanded(child: lines),
      ],
    );
  }
}

/// Beside an empty ring, where the categories would be.
class NothingSpent extends StatelessWidget {
  const NothingSpent({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Text(
      AppStrings.nothingSpent,
      textAlign: TextRoom.stacked(context) ? TextAlign.center : null,
      style: HomeSpec.text(context, 13, color: HomeSpec.muted(context)),
    ),
  );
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
            style: HomeSpec.text(context, 12),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          percent,
          style: HomeSpec.text(context, 12, weight: FontWeight.w700),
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
            // Its own size: the ring has room for no more. The ring grows
            // as a whole with larger text, and the total is under it too.
            MediaQuery.withNoTextScaling(
              child: Center(
                child: SizedBox(
                  width: 78,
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
                              15,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        AppStrings.totalSpentThisMonth,
                        textAlign: TextAlign.center,
                        style: HomeSpec.text(
                          context,
                          11,
                          weight: FontWeight.w500,
                          height: 1.2,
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
        slice.color = HomeSpec.category(i);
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
    this.me,
    this.onEntry,
  });

  /// Your user id, and what opens one of your transactions to change it.
  final String? me;
  final ValueChanged<TransactionRow>? onEntry;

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
      padding: const EdgeInsets.fromLTRB(19, 10, 19, 24),
      child: GrowMotion(
        duration: const Duration(milliseconds: 280),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.recentTransactions,
                      style: HomeSpec.text(
                        context,
                        16,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (canExpand)
                    _ExpandLink(expanded: expanded, onTap: onToggle),
                ],
              ),
            ),
            if (loading)
              const _TransactionBone()
            else if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 5, 0, 6),
                child: Text(
                  AppStrings.nothingYet,
                  style: HomeSpec.text(
                    context,
                    13,
                    color: HomeSpec.muted(context),
                  ),
                ),
              ),
            for (var i = 0; i < rows.length; i++)
              EntranceMotion(
                delay: Duration(milliseconds: 40 * i),
                offsetY: 6,
                child: _TransactionLine(
                  row: rows[i],
                  name:
                      categoryNames[rows[i].entry.categoryId] ??
                      rows[i].entry.categoryId,
                  currency: currency,
                  onTap: onEntry == null || rows[i].entry.ownerId != me
                      ? null
                      : () => onEntry!(rows[i]),
                ),
              ),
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
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                expanded ? AppStrings.showLess : AppStrings.expand,
                style: HomeSpec.text(
                  context,
                  13,
                  weight: FontWeight.w600,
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
    height: 44,
    child: Padding(
      padding: EdgeInsets.fromLTRB(2, 6.5, 15, 6.5),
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
    this.onTap,
  });

  final TransactionRow row;
  final String name;
  final Currency currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final e = row.entry;
    // Figma: "₱ 650.00", a space after the symbol.
    final amount =
        '${row.isExpense ? '' : '+'}${currency.symbol} '
        '${e.amount.format(currency, showSymbol: false)}';
    return EntryTap(
      onTap: onTap,
      // The space between two lines belongs to them, so each is 44 to tap.
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.fromLTRB(2, 6, 0, 6),
        child: Row(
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
                      13,
                      weight: FontWeight.w800,
                      color: context.fade(0xB3),
                    ),
                  ),
                  Text(
                    AppStrings.transactionWhen(e.date, e.createdAt?.toLocal()),
                    style: HomeSpec.text(
                      context,
                      11,
                      color: HomeSpec.muted(context),
                    ),
                  ),
                  WaitingTag(e.id, color: HomeSpec.muted(context)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FitAmount(
              maxWidth: 180,
              child: Text(
                amount,
                style: HomeSpec.text(
                  context,
                  13,
                  weight: FontWeight.w800,
                  color: row.isExpense
                      ? context.fade(0xC9)
                      : HomeSpec.green(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
