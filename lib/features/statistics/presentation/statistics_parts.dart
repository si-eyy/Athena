import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_shadows.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/profile/presentation/user_photo.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_banner.dart';
import 'package:athena/shared/widgets/athena_notification.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';

/// Values from the Figma frames "Statistics Daily Solo" (155:577) and
/// "Statistics Daily Shared" (155:411).
abstract final class StatsSpec {
  static Color page(BuildContext c) =>
      c.pick(const Color(0xFFF4F7FC), AppColors.darkBottom);
  static Color navy(BuildContext c) =>
      c.pick(const Color(0xFF1D3557), AppColors.darkText);
  static Color slate(BuildContext c) =>
      c.pick(const Color(0xFF5A6785), AppColors.darkMuted);
  static Color steel(BuildContext c) =>
      c.pick(const Color(0xFF35678A), const Color(0xFF8FC1E3));
  static Color cardBorder(BuildContext c) =>
      c.pick(const Color(0xFFE1E7F0), AppColors.darkBorder);
  static Color track(BuildContext c) =>
      c.pick(const Color(0xFFE9EEF5), AppColors.darkTrack);
  static Color avatar(BuildContext c) =>
      c.pick(const Color(0xFFDDEAF4), const Color(0xFF2A3B66));
  static Color badge(BuildContext c) =>
      c.pick(const Color(0xFFE7F1F7), const Color(0xFF2A3B66));
  static Color tabText(BuildContext c) =>
      c.pick(HomeSpec.blue, AppColors.darkAccent);
  static Color red(BuildContext c) =>
      c.pick(const Color(0xFFC8271F), AppColors.darkDanger);
  static Color green(BuildContext c) =>
      c.pick(const Color(0xFF1A7540), AppColors.darkSuccess);
  static Color amber(BuildContext c) =>
      c.pick(const Color(0xFF9A5B00), AppColors.warning);

  /// A status as a bar: amber can stay bright there, it is not text.
  static Color bar(BuildContext c, BudgetStatus s) =>
      s == BudgetStatus.gettingClose
      ? c.pick(const Color(0xFFE08A00), AppColors.warning)
      : status(c, s).$1;

  /// The header's title, button, chip and tabs share one column: 14 px in
  /// from the header's edges on both sides.
  static const double headerLeft = 20;
  static const double headerInner = 350;

  static BoxDecoration card(BuildContext c) => BoxDecoration(
    color: HomeSpec.card(c),
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: cardBorder(c)),
    boxShadow: [cssShadow(0, 3, 10, const Color(0x0A1D3557))],
  );

  /// Text in the main color, at Figma's size and weight.
  static TextStyle text(
    BuildContext context,
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
  }) => HomeSpec.text(
    context,
    size,
    weight: weight,
    color: color ?? navy(context),
  );

  /// The colors for a budget status: text and fill, then the soft
  /// background behind it.
  static (Color, Color) status(BuildContext c, BudgetStatus s) => switch (s) {
    BudgetStatus.overspending => (
      red(c),
      c.pick(const Color(0xFFFFF0EF), AppColors.darkDangerTint),
    ),
    BudgetStatus.gettingClose => (
      amber(c),
      c.pick(const Color(0xFFFFF5E3), AppColors.darkWarningTint),
    ),
    BudgetStatus.onTrack => (
      green(c),
      c.pick(const Color(0xFFE8F7EF), AppColors.darkSuccessTint),
    ),
    BudgetStatus.noBudget => (
      slate(c),
      c.pick(const Color(0xFFEEF2F8), AppColors.darkNeutralTint),
    ),
  };

  /// "₱1,120": Statistics shows whole amounts like Figma.
  static String whole(Money m, Currency c) => m.format(c, showFraction: false);
}

/// An icon for a category, matched on its name.
IconData categoryIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('food')) return Icons.restaurant_rounded;
  if (n.contains('bill')) return Icons.receipt_long_rounded;
  if (n.contains('transport')) return Icons.directions_bus_rounded;
  if (n.contains('educ')) return Icons.school_rounded;
  if (n.contains('leisure')) return Icons.sports_esports_rounded;
  if (n.contains('shop')) return Icons.shopping_bag_rounded;
  if (n.contains('health')) return Icons.favorite_rounded;
  return Icons.category_rounded;
}

/// The frosted Daily / Weekly / Monthly switch with the white pill sliding
/// to the chosen tab. Three equal slots, the same gap on every side of the
/// pill, and 44 px tall so it is easy to tap (Figma: 37).
class StatsPeriodTabs extends StatelessWidget {
  const StatsPeriodTabs({
    required this.index,
    required this.onChanged,
    super.key,
  });

  final int index;
  final ValueChanged<int> onChanged;

  static const _labels = [
    AppStrings.daily,
    AppStrings.weekly,
    AppStrings.monthly,
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          // The pill keeps its gap of 4; the tabs take taps right up to the
          // edge, 44 high.
          child: SizedBox(
            width: StatsSpec.headerInner,
            height: 44,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: AnimatedAlign(
                    duration: Motion.reduced(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment(index - 1, 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / _labels.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        key: const ValueKey('period-pill'),
                        decoration: BoxDecoration(
                          color: HomeSpec.card(context),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: AppShadows.selected,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _labels.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == index,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onChanged(i),
                              child: Center(
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  style: StatsSpec.text(
                                    context,
                                    13,
                                    weight: FontWeight.w700,
                                    color: i == index
                                        ? StatsSpec.tabText(context)
                                        : Colors.white,
                                  ),
                                  child: Text(_labels[i]),
                                ),
                              ),
                            ),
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

/// "Separate budget · Charles": the gradient chip with a link icon.
class StatsModeChip extends StatelessWidget {
  const StatsModeChip({required this.text, required this.onTap, super.key});

  static double height(BuildContext c) => 32 + TextRoom.extra(c, 12);

  /// Room above and under the chip that takes taps too, for 44 in all.
  static const double margin = 6;

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: AppStrings.switchBudgetView,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            key: const ValueKey('mode-chip'),
            width: StatsSpec.headerInner,
            height: height(context),
            margin: const EdgeInsets.symmetric(vertical: margin),
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFE1E7F0)),
              gradient: LinearGradient(colors: HomeSpec.header(context)),
            ),
            child: Row(
              children: [
                const Icon(Icons.link_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    child: Bone(
                      key: ValueKey(text),
                      width: 148,
                      onHeader: true,
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StatsSpec.text(
                          context,
                          12,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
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

/// "Daily Spending": the donut, the legend and the period budget bar.
class StatsSpendingCard extends StatelessWidget {
  const StatsSpendingCard({
    required this.title,
    required this.badge,
    required this.stats,
    required this.categoryNames,
    required this.currency,
    super.key,
  });

  final String title;
  final String badge;
  final PeriodStats stats;
  final Map<String, String> categoryNames;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final snap = stats.snapshot;
    final hasBudget = snap.planned.isPositive;
    final loading = SkeletonScope.showing(context);
    return Container(
      width: 358,
      decoration: StatsSpec.card(context),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: StatsSpec.text(
                        context,
                        14,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      AppStrings.distribution,
                      style: StatsSpec.text(
                        context,
                        12,
                        color: StatsSpec.slate(context),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: StatsSpec.badge(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: StatsSpec.text(
                    context,
                    11,
                    weight: FontWeight.w700,
                    color: StatsSpec.steel(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ChartAndLegend(
            chart: StatsDonut(
              categories: stats.categories,
              total: stats.totalSpent,
              currency: currency,
            ),
            legend: [
              if (loading)
                for (var i = 0; i < AppColors.categories.length; i++)
                  LegendBone(index: i, height: 16)
              else if (!stats.totalSpent.isPositive)
                const NothingSpent()
              else
                for (var i = 0; i < stats.categories.length; i++)
                  if (stats.categories[i].shareBps > 0)
                    _LegendRow(
                      color: HomeSpec.category(i),
                      name:
                          categoryNames[stats.categories[i].categoryId] ??
                          stats.categories[i].categoryId,
                      percent: displayPercent(stats.categories[i].shareBps),
                    ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Bone(
                  width: 92,
                  child: Text(
                    hasBudget
                        ? AppStrings.ofPeriodBudget(displayPercent(snap.pctBps))
                        : AppStrings.noPeriodBudget,
                    style: StatsSpec.text(
                      context,
                      11,
                      weight: FontWeight.w700,
                      color: StatsSpec.slate(context),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Bone(
                width: 64,
                align: Alignment.centerRight,
                child: Text(
                  hasBudget
                      ? '${StatsSpec.whole(snap.spent, currency)} / '
                            '${StatsSpec.whole(snap.planned, currency)}'
                      : StatsSpec.whole(snap.spent, currency),
                  style: StatsSpec.text(context, 12, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          StatsBar(
            fillBps: snap.fillBps,
            color: StatsSpec.bar(context, snap.status),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.name,
    required this.percent,
  });

  final Color color;
  final String name;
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
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: StatsSpec.text(context, 12, weight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          percent,
          style: StatsSpec.text(context, 12, weight: FontWeight.w800),
        ),
      ],
    );
  }
}

/// The 116 px category ring with TOTAL in the middle. It sweeps in.
class StatsDonut extends StatelessWidget {
  const StatsDonut({
    required this.categories,
    required this.total,
    required this.currency,
    super.key,
  });

  final List<CategoryTotal> categories;
  final Money total;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final shares = [for (final c in categories) c.amount.minor.toDouble()];
    return SizedBox(
      width: 116,
      height: 116,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            key: ValueKey(Object.hashAll(shares)),
            tween: Tween(begin: 0, end: 1),
            duration: Motion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: const Size.square(116),
              painter: _RingPainter(
                shares: shares,
                progress: t,
                track: StatsSpec.track(context),
              ),
            ),
          ),
          const Bone.ring(thickness: _RingPainter.stroke),
          // Its own size, like the ring on Home: the ring grows as a whole.
          MediaQuery.withNoTextScaling(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.total,
                  style: StatsSpec.text(
                    context,
                    11,
                    weight: FontWeight.w700,
                    color: StatsSpec.slate(context),
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Bone(
                      width: 44,
                      align: Alignment.center,
                      child: Text(
                        StatsSpec.whole(total, currency),
                        style: StatsSpec.text(
                          context,
                          15,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.shares,
    required this.progress,
    required this.track,
  });

  /// The empty ring.
  final Color track;

  final List<double> shares;
  final double progress;

  static const double stroke = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final sum = shares.fold<double>(0, (a, b) => a + b);
    if (sum <= 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
      return;
    }
    var start = -math.pi / 2;
    final full = math.pi * 2 * progress;
    for (var i = 0; i < shares.length; i++) {
      if (shares[i] <= 0) continue;
      final sweep = full * shares[i] / sum;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        paint..color = HomeSpec.category(i),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.shares != shares || old.track != track;
}

/// An 8 px rounded track filled to [fillBps].
class StatsBar extends StatelessWidget {
  const StatsBar({required this.fillBps, required this.color, super.key});

  final int fillBps;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: StatsSpec.track(context))),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fillBps / kBpsFull),
              duration: Motion.reduced(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FractionallySizedBox(
                widthFactor: v.clamp(0, 1),
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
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

/// One person's budget: who, spent, used, status and top category. Full
/// width when solo; half width side by side with a partner.
class StatsMemberCard extends StatelessWidget {
  const StatsMemberCard({
    required this.result,
    required this.name,
    required this.currency,
    required this.categoryNames,
    required this.width,
    super.key,
    this.categoryOrder = const [],
  });

  /// The categories as the chart lists them, for the same colours.
  final List<String> categoryOrder;

  final MemberResult result;
  final String name;
  final Currency currency;
  final Map<String, String> categoryNames;
  final double width;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final c = currency;
    final hasBudget = r.budget.isPositive;
    final (ink, soft) = StatsSpec.status(context, r.status);
    final top = r.topCategoryId == null
        ? null
        : categoryNames[r.topCategoryId] ?? r.topCategoryId;
    final topIndex = categoryOrder.indexOf(r.topCategoryId ?? '');
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final fill = r.pctBps > kBpsFull ? kBpsFull : r.pctBps;
    return Container(
      width: width,
      decoration: StatsSpec.card(context),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Bone(
                solid: true,
                radius: 15,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: StatsSpec.avatar(context),
                    shape: BoxShape.circle,
                  ),
                  child: UserPhoto(
                    userId: r.memberId,
                    fallback: Center(
                      child: Text(
                        initial,
                        style: StatsSpec.text(
                          context,
                          11,
                          weight: FontWeight.w800,
                          color: StatsSpec.steel(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Bone(
                      width: 84,
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StatsSpec.text(
                          context,
                          14,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Bone(
                      child: Text(
                        hasBudget
                            ? AppStrings.budgetOf(StatsSpec.whole(r.budget, c))
                            : AppStrings.noBudgetCaps,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StatsSpec.text(
                          context,
                          11,
                          weight: FontWeight.w700,
                          color: StatsSpec.slate(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            AppStrings.spentCaps,
            style: StatsSpec.text(
              context,
              11,
              weight: FontWeight.w700,
              color: StatsSpec.slate(context),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Bone(
              width: 92,
              child: CountUpMoney(
                value: r.spent,
                currency: c,
                showFraction: false,
                style: StatsSpec.text(
                  context,
                  21,
                  weight: FontWeight.w800,
                  color: r.status == BudgetStatus.overspending
                      ? StatsSpec.red(context)
                      : StatsSpec.navy(context),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            // On one line, or two when the amount needs the room.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Bone(
                  width: 56,
                  child: Text(
                    hasBudget
                        ? AppStrings.usedPct(displayPercent(r.pctBps))
                        : AppStrings.status(BudgetStatus.noBudget),
                    style: StatsSpec.text(context, 12, weight: FontWeight.w800),
                  ),
                ),
                if (hasBudget)
                  Text(
                    r.over.isPositive
                        ? AppStrings.overBy(StatsSpec.whole(r.over, c))
                        : AppStrings.leftToSpend(StatsSpec.whole(r.left, c)),
                    style: StatsSpec.text(
                      context,
                      11,
                      color: StatsSpec.slate(context),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          StatsBar(fillBps: fill, color: StatsSpec.bar(context, r.status)),
          const SizedBox(height: 10),
          Bone(
            solid: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: soft,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: ink,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      AppStrings.status(r.status),
                      style: StatsSpec.text(
                        context,
                        11,
                        weight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Bone(
                solid: true,
                child: Icon(
                  top == null ? Icons.category_rounded : categoryIcon(top),
                  size: 17,
                  color: topIndex < 0
                      ? StatsSpec.slate(context)
                      : HomeSpec.category(topIndex),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.topSpending,
                      style: StatsSpec.text(
                        context,
                        11,
                        weight: FontWeight.w700,
                        color: StatsSpec.slate(context),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Bone(
                      width: 78,
                      child: Text(
                        top ?? AppStrings.nothingSpent,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StatsSpec.text(
                          context,
                          13,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Planned, spent and remaining across the people shown.
class StatsSnapshotCard extends StatelessWidget {
  const StatsSnapshotCard({
    required this.title,
    required this.snapshot,
    required this.currency,
    super.key,
  });

  final String title;
  final Snapshot snapshot;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    final c = currency;
    Widget total(
      String label,
      String value,
      Color color,
      CrossAxisAlignment a,
    ) => Column(
      crossAxisAlignment: a,
      children: [
        Text(
          label,
          style: StatsSpec.text(context, 11, color: StatsSpec.slate(context)),
        ),
        const SizedBox(height: 2),
        Bone(
          width: 58,
          align: switch (a) {
            CrossAxisAlignment.start => Alignment.centerLeft,
            CrossAxisAlignment.end => Alignment.centerRight,
            _ => Alignment.center,
          },
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: StatsSpec.text(
                context,
                14,
                weight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
    final remaining = s.remaining.isNegative
        ? '-${StatsSpec.whole(Money(-s.remaining.minor), c)}'
        : StatsSpec.whole(s.remaining, c);
    return Container(
      width: 358,
      decoration: StatsSpec.card(context),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: StatsSpec.text(context, 14, weight: FontWeight.w800),
                ),
              ),
              Bone(
                align: Alignment.centerRight,
                child: Text(
                  s.planned.isPositive
                      ? AppStrings.usedPct(displayPercent(s.pctBps))
                      : AppStrings.status(BudgetStatus.noBudget),
                  style: StatsSpec.text(
                    context,
                    12,
                    weight: FontWeight.w800,
                    color: StatsSpec.steel(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: total(
                  AppStrings.planned,
                  StatsSpec.whole(s.planned, c),
                  StatsSpec.navy(context),
                  CrossAxisAlignment.start,
                ),
              ),
              Expanded(
                child: total(
                  AppStrings.spentLabel,
                  StatsSpec.whole(s.spent, c),
                  StatsSpec.navy(context),
                  CrossAxisAlignment.center,
                ),
              ),
              Expanded(
                child: total(
                  AppStrings.remaining,
                  remaining,
                  s.remaining.isNegative
                      ? StatsSpec.red(context)
                      : StatsSpec.green(context),
                  CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The status banner over the page: Athena standing beside a bubble
/// with "Charles · Overspending" and how far along the plan is, or her
/// nudge when there is no budget.
class StatsStatusBanner extends StatelessWidget {
  const StatsStatusBanner({
    required this.status,
    required this.title,
    required this.detail,
    super.key,
  });

  final BudgetStatus status;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final (ink, _) = StatsSpec.status(context, status);
    return SizedBox(
      width: AthenaNotification.width,
      child: AthenaBanner(
        status: status,
        notice: AthenaNotice.forStatus(status),
        title: title,
        titleColor: ink,
        message: detail,
      ),
    );
  }
}
