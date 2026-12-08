import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_banner.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Values from the Figma frames "Statistics Daily Solo" (155:577) and
/// "Statistics Daily Shared" (155:411).
abstract final class StatsSpec {
  static const Color page = Color(0xFFF4F7FC);
  static const Color navy = Color(0xFF1D3557);
  static const Color slate = Color(0xFF6D7A96);
  static const Color steel = Color(0xFF457B9D);
  static const Color cardBorder = Color(0xFFE1E7F0);
  static const Color track = Color(0xFFE9EEF5);
  static const Color avatar = Color(0xFFDDEAF4);
  static const Color badge = Color(0xFFE7F1F7);
  static const Color tabText = Color(0xFF6D91C5);
  static const Color red = Color(0xFFF04444);
  static const Color green = Color(0xFF22A86A);
  static const Color amber = Color(0xFFE08A00);

  /// The legend markers, in category order (Food & Dining first).
  static const List<Color> categories = [
    Color(0xFFF47B45),
    Color(0xFF3A86FF),
    Color(0xFF28A8A1),
    Color(0xFF8B5CF6),
    Color(0xFFE34A9A),
    Color(0xFF9A6B4A),
    Color(0xFF6B7280),
  ];

  static Color category(int i) => categories[i % categories.length];

  static BoxDecoration card = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: cardBorder),
    boxShadow: [cssShadow(0, 3, 10, const Color(0x0A1D3557))],
  );

  /// Text in the main color, at Figma's size and weight.
  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = navy,
  }) => HomeSpec.text(size, weight: weight, color: color);

  /// The colors for a budget status: text and fill, then the soft
  /// background behind it.
  static (Color, Color) status(BudgetStatus s) => switch (s) {
    BudgetStatus.overspending => (red, const Color(0xFFFFF0EF)),
    BudgetStatus.gettingClose => (amber, const Color(0xFFFFF5E3)),
    BudgetStatus.onTrack => (green, const Color(0xFFE8F7EF)),
    BudgetStatus.noBudget => (slate, const Color(0xFFEEF2F8)),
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

/// The frosted Daily / Weekly / Monthly switch (351 x 37) with the white
/// pill sliding to the chosen tab.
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
    const slot = 343 / 3;
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          width: 351,
          height: 37,
          decoration: BoxDecoration(
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: Motion.reduced(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: 3 + slot * index,
                top: 3,
                width: 114,
                height: 30,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: HomeSpec.cardBorder),
                  ),
                ),
              ),
              Row(
                children: [
                  const SizedBox(width: 3),
                  for (var i = 0; i < 3; i++)
                    Semantics(
                      button: true,
                      selected: i == index,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: SizedBox(
                          width: slot,
                          height: 35,
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: StatsSpec.text(
                                13,
                                weight: FontWeight.w700,
                                color: i == index
                                    ? StatsSpec.tabText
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
            ],
          ),
        ),
      ),
    );
  }
}

/// "Separate budget · Charles": the 347 px gradient chip with a link icon.
class StatsModeChip extends StatelessWidget {
  const StatsModeChip({required this.text, required this.onTap, super.key});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: AppStrings.switchBudgetView,
      child: PressMotion(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 347,
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFE1E7F0)),
              gradient: const LinearGradient(
                colors: [HomeSpec.blue, HomeSpec.headerEnd],
              ),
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
                    child: Text(
                      text,
                      key: ValueKey(text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StatsSpec.text(
                        12,
                        weight: FontWeight.w700,
                        color: Colors.white,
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
    final (statusInk, _) = StatsSpec.status(snap.status);
    return Container(
      width: 358,
      decoration: StatsSpec.card,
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
                      style: StatsSpec.text(13, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      AppStrings.distribution,
                      style: StatsSpec.text(9, color: StatsSpec.slate),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: StatsSpec.badge,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: StatsSpec.text(
                    8,
                    weight: FontWeight.w700,
                    color: StatsSpec.steel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              StatsDonut(
                categories: stats.categories,
                total: stats.totalSpent,
                currency: currency,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < stats.categories.length; i++) ...[
                      if (i > 0) const SizedBox(height: 5),
                      _LegendRow(
                        color: StatsSpec.category(i),
                        name:
                            categoryNames[stats.categories[i].categoryId] ??
                            stats.categories[i].categoryId,
                        percent: displayPercent(stats.categories[i].shareBps),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  hasBudget
                      ? AppStrings.ofPeriodBudget(displayPercent(snap.pctBps))
                      : AppStrings.noPeriodBudget,
                  style: StatsSpec.text(
                    9,
                    weight: FontWeight.w700,
                    color: StatsSpec.slate,
                  ),
                ),
              ),
              Text(
                hasBudget
                    ? '${StatsSpec.whole(snap.spent, currency)} / '
                          '${StatsSpec.whole(snap.planned, currency)}'
                    : StatsSpec.whole(snap.spent, currency),
                style: StatsSpec.text(9, weight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 5),
          StatsBar(fillBps: snap.fillBps, color: statusInk),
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
    return SizedBox(
      height: 12,
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StatsSpec.text(9, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 6),
          Text(percent, style: StatsSpec.text(9, weight: FontWeight.w800)),
        ],
      ),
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
              painter: _RingPainter(shares: shares, progress: t),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.total,
                style: StatsSpec.text(
                  8,
                  weight: FontWeight.w700,
                  color: StatsSpec.slate,
                ),
              ),
              const SizedBox(height: 1),
              SizedBox(
                width: 64,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    StatsSpec.whole(total, currency),
                    style: StatsSpec.text(13, weight: FontWeight.w800),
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

class _RingPainter extends CustomPainter {
  _RingPainter({required this.shares, required this.progress});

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
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        paint..color = StatsSpec.track,
      );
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
        paint..color = StatsSpec.category(i),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.shares != shares;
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
            const Positioned.fill(child: ColoredBox(color: StatsSpec.track)),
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
  });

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
    final (ink, soft) = StatsSpec.status(r.status);
    final top = r.topCategoryId == null
        ? null
        : categoryNames[r.topCategoryId] ?? r.topCategoryId;
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final fill = r.pctBps > kBpsFull ? kBpsFull : r.pctBps;
    return Container(
      width: width,
      decoration: StatsSpec.card,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: StatsSpec.avatar,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: StatsSpec.text(
                    11,
                    weight: FontWeight.w800,
                    color: StatsSpec.steel,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StatsSpec.text(14, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      hasBudget
                          ? AppStrings.budgetOf(StatsSpec.whole(r.budget, c))
                          : AppStrings.noBudgetCaps,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StatsSpec.text(
                        9,
                        weight: FontWeight.w700,
                        color: StatsSpec.slate,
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
              9,
              weight: FontWeight.w700,
              color: StatsSpec.slate,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUpMoney(
              value: r.spent,
              currency: c,
              showFraction: false,
              style: StatsSpec.text(
                21,
                weight: FontWeight.w800,
                color: r.status == BudgetStatus.overspending
                    ? StatsSpec.red
                    : StatsSpec.navy,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  hasBudget
                      ? AppStrings.usedPct(displayPercent(r.pctBps))
                      : AppStrings.status(BudgetStatus.noBudget),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StatsSpec.text(10, weight: FontWeight.w800),
                ),
              ),
              if (hasBudget)
                Text(
                  r.over.isPositive
                      ? AppStrings.overBy(StatsSpec.whole(r.over, c))
                      : AppStrings.leftToSpend(StatsSpec.whole(r.left, c)),
                  style: StatsSpec.text(9, color: StatsSpec.slate),
                ),
            ],
          ),
          const SizedBox(height: 6),
          StatsBar(fillBps: fill, color: ink),
          const SizedBox(height: 10),
          Container(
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
                  decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    AppStrings.status(r.status),
                    style: StatsSpec.text(
                      9,
                      weight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                top == null ? Icons.category_rounded : categoryIcon(top),
                size: 13,
                color: const Color(0xFFF47B45),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.topSpending,
                      style: StatsSpec.text(
                        8,
                        weight: FontWeight.w700,
                        color: StatsSpec.slate,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      top ?? AppStrings.nothingSpent,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StatsSpec.text(10, weight: FontWeight.w700),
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
        Text(label, style: StatsSpec.text(9, color: StatsSpec.slate)),
        const SizedBox(height: 2),
        Text(
          value,
          style: StatsSpec.text(14, weight: FontWeight.w800, color: color),
        ),
      ],
    );
    final remaining = s.remaining.isNegative
        ? '-${StatsSpec.whole(Money(-s.remaining.minor), c)}'
        : StatsSpec.whole(s.remaining, c);
    return Container(
      width: 358,
      decoration: StatsSpec.card,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: StatsSpec.text(12, weight: FontWeight.w800),
                ),
              ),
              Text(
                s.planned.isPositive
                    ? AppStrings.usedPct(displayPercent(s.pctBps))
                    : AppStrings.status(BudgetStatus.noBudget),
                style: StatsSpec.text(
                  10,
                  weight: FontWeight.w800,
                  color: StatsSpec.steel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              total(
                AppStrings.planned,
                StatsSpec.whole(s.planned, c),
                StatsSpec.navy,
                CrossAxisAlignment.start,
              ),
              total(
                AppStrings.spentLabel,
                StatsSpec.whole(s.spent, c),
                StatsSpec.navy,
                CrossAxisAlignment.center,
              ),
              total(
                AppStrings.remaining,
                remaining,
                s.remaining.isNegative ? StatsSpec.red : StatsSpec.green,
                CrossAxisAlignment.end,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The status banner under the cards: Athena standing beside a bubble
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
    final (ink, _) = StatsSpec.status(status);
    return SizedBox(
      width: 358,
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
