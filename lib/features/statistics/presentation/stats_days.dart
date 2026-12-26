import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/presentation/day_strip.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';

/// The date the page is about, the way back to today, and the days.
class StatsCalendar extends StatelessWidget {
  const StatsCalendar({
    required this.today,
    required this.selected,
    required this.period,
    required this.totals,
    required this.currency,
    required this.onDay,
    super.key,
  });

  final CalendarDate today;
  final CalendarDate selected;
  final Period period;
  final Map<CalendarDate, DayTotal> totals;
  final Currency currency;

  /// Null means back to today.
  final ValueChanged<CalendarDate?> onDay;

  void _choose(CalendarDate day) => onDay(day == today ? null : day);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 11),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppStrings.periodName(period),
                    style: StatsSpec.text(context, 17, weight: FontWeight.w800),
                  ),
                ),
              ),
              if (selected != today)
                Semantics(
                  button: true,
                  label: AppStrings.backToToday,
                  excludeSemantics: true,
                  child: PressMotion(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onDay(null),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Center(
                          heightFactor: 1,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: HomeSpec.card(context),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: StatsSpec.cardBorder(context),
                              ),
                            ),
                            child: Text(
                              AppStrings.today,
                              style: StatsSpec.text(
                                context,
                                12,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              DayPickButton(
                today: today,
                selected: selected,
                first: DayStrip.firstDay(today, totals.keys),
                onDay: _choose,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        DayStrip(
          today: today,
          selected: selected,
          period: period.type == PeriodType.daily ? null : period,
          totals: totals,
          currency: currency,
          width: 390,
          onDay: _choose,
        ),
      ],
    );
  }
}

/// Every expense and income in the chosen day, week or month: the first
/// few, then all of them.
class StatsTransactionsCard extends StatefulWidget {
  const StatsTransactionsCard({
    required this.rows,
    required this.period,
    required this.isNow,
    required this.categoryNames,
    required this.categoryOrder,
    required this.currency,
    required this.onAdd,
    super.key,
    this.ownerName,
    this.me,
    this.onEntry,
  });

  /// Your user id, and what opens one of your entries to change it.
  final String? me;
  final ValueChanged<TransactionRow>? onEntry;

  final List<TransactionRow> rows;
  final Period period;

  /// Whether today is inside [period].
  final bool isNow;
  final Map<String, String> categoryNames;

  /// The categories as the chart above lists them, for the same colours.
  final List<String> categoryOrder;
  final Currency currency;
  final VoidCallback onAdd;

  /// Whose entry it is, in the shared view.
  final String Function(LedgerEntry entry)? ownerName;

  static const int few = 5;

  @override
  State<StatsTransactionsCard> createState() => _StatsTransactionsCardState();
}

class _StatsTransactionsCardState extends State<StatsTransactionsCard> {
  var _all = false;

  @override
  void didUpdateWidget(StatsTransactionsCard old) {
    super.didUpdateWidget(old);
    if (old.period.start != widget.period.start ||
        old.period.type != widget.period.type) {
      _all = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final loading = SkeletonScope.showing(context);
    final shown = _all ? rows : rows.take(StatsTransactionsCard.few).toList();
    return Container(
      width: 358,
      decoration: StatsSpec.card(context),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      child: GrowMotion(
        duration: const Duration(milliseconds: 260),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.transactions,
                    style: StatsSpec.text(context, 14, weight: FontWeight.w800),
                  ),
                ),
                if (rows.isNotEmpty)
                  Text(
                    AppStrings.entryCount(rows.length),
                    style: StatsSpec.text(
                      context,
                      11,
                      weight: FontWeight.w600,
                      color: StatsSpec.slate(context),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (loading)
              for (var i = 0; i < 2; i++) const _RowBone()
            else if (rows.isEmpty)
              _Nothing(isNow: widget.isNow, onAdd: widget.onAdd)
            else
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 48,
                    color: StatsSpec.track(context),
                  ),
                EntranceMotion(
                  key: ValueKey(shown[i].entry.id),
                  delay: Duration(milliseconds: 30 * i.clamp(0, 6)),
                  offsetY: 6,
                  child: _Row(
                    row: shown[i],
                    name:
                        widget.categoryNames[shown[i].entry.categoryId] ??
                        shown[i].entry.categoryId,
                    color: _color(shown[i].entry.categoryId),
                    currency: widget.currency,
                    withDate: widget.period.type != PeriodType.daily,
                    owner: widget.ownerName?.call(shown[i].entry),
                    onTap:
                        widget.onEntry == null ||
                            shown[i].entry.ownerId != widget.me
                        ? null
                        : () => widget.onEntry!(shown[i]),
                  ),
                ),
              ],
            if (rows.length > StatsTransactionsCard.few)
              _ShowAll(
                label: _all
                    ? AppStrings.showLess
                    : AppStrings.showAll(rows.length),
                onTap: () => setState(() => _all = !_all),
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Color _color(String categoryId) {
    final i = widget.categoryOrder.indexOf(categoryId);
    return HomeSpec.category(i < 0 ? AppColors.categories.length - 1 : i);
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.row,
    required this.name,
    required this.color,
    required this.currency,
    required this.withDate,
    required this.owner,
    this.onTap,
  });

  final VoidCallback? onTap;
  final TransactionRow row;
  final String name;
  final Color color;
  final Currency currency;
  final bool withDate;
  final String? owner;

  @override
  Widget build(BuildContext context) {
    final e = row.entry;
    final base = row.isExpense ? color : StatsSpec.green(context);
    // Lighter on dark cards, where the browns and greys would sink.
    final tint = context.isDark ? Color.lerp(base, Colors.white, 0.3)! : base;
    final time = AppStrings.entryTime(e);
    final about = [
      ?owner,
      if (withDate) AppStrings.shortDate(e.date),
      ?time,
    ].join(' · ');
    return EntryTap(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: MergeSemantics(
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: context.isDark ? 0.24 : 0.13),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  row.isExpense ? categoryIcon(name) : Icons.south_west_rounded,
                  size: 18,
                  color: tint,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      // The most that keeps "Transportation" in one piece.
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.75),
                      style: StatsSpec.text(
                        context,
                        13,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (about.isNotEmpty)
                      Text(
                        about,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: StatsSpec.text(
                          context,
                          11,
                          color: StatsSpec.slate(context),
                        ),
                      ),
                    WaitingTag(e.id, color: StatsSpec.slate(context)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${row.isExpense ? '' : '+'}${e.amount.format(currency)}',
                style: StatsSpec.text(
                  context,
                  13,
                  weight: FontWeight.w800,
                  color: row.isExpense ? null : StatsSpec.green(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowBone extends StatelessWidget {
  const _RowBone();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Bone(solid: true, radius: 11, child: SizedBox.square(dimension: 36)),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Bone(solid: true, child: SizedBox(width: 104, height: 10)),
              SizedBox(height: 7),
              Bone(solid: true, child: SizedBox(width: 60, height: 8)),
            ],
          ),
        ),
        Bone(solid: true, child: SizedBox(width: 58, height: 10)),
      ],
    ),
  );
}

class _Nothing extends StatelessWidget {
  const _Nothing({required this.isNow, required this.onAdd});

  final bool isNow;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Row(
      children: [
        Expanded(
          child: Text(
            isNow ? AppStrings.nothingToday : AppStrings.nothingThen,
            style: StatsSpec.text(context, 12, color: StatsSpec.slate(context)),
          ),
        ),
        // New entries are dated today, so only today offers it.
        if (isNow)
          _TextButton(label: AppStrings.addOne, onTap: onAdd, width: 64),
      ],
    ),
  );
}

class _ShowAll extends StatelessWidget {
  const _ShowAll({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Divider(height: 1, thickness: 1, color: StatsSpec.track(context)),
      _TextButton(label: label, onTap: onTap),
    ],
  );
}

class _TextButton extends StatelessWidget {
  const _TextButton({required this.label, required this.onTap, this.width});

  final String label;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: width ?? 0, minHeight: 44),
        child: Center(
          widthFactor: width == null ? null : 1,
          heightFactor: 1,
          child: Text(
            label,
            maxLines: 1,
            style: StatsSpec.text(
              context,
              12,
              weight: FontWeight.w700,
              color: context.pick(
                const Color(0xFF3F5FA6),
                HomeSpec.accent(context),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
