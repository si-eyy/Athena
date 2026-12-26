import 'dart:math' as math;
import 'dart:ui';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A row of days to swipe through, each with what was spent on it. Today is
/// near the right, with tomorrow faint beside it; older days are to the
/// left. Used on Home and on Statistics.
class DayStrip extends StatefulWidget {
  const DayStrip({
    required this.today,
    required this.selected,
    required this.totals,
    required this.currency,
    required this.width,
    required this.onDay,
    super.key,
    this.period,
  });

  final CalendarDate today;
  final CalendarDate selected;
  final Map<CalendarDate, DayTotal> totals;
  final Currency currency;
  final double width;
  final ValueChanged<CalendarDate> onDay;

  /// The week or month around [selected], tinted.
  final Period? period;

  /// Text grows up to this; the days grow with it.
  static const double maxTextScale = 1.7;

  static double _scale(BuildContext c) =>
      (MediaQuery.textScalerOf(c).scale(100) / 100).clamp(1, maxTextScale);

  /// 92 at the usual text size: two lines of 12 px text grow around 44 px.
  static double height(BuildContext c) => 92 + 33 * (_scale(c) - 1);

  /// A little over seven days across, so the cut-off one shows there is
  /// more. Larger text gets wider days, and fewer of them.
  static double slot(BuildContext c, double width) =>
      width / (_scale(c) > 1.2 ? 5.4 : 7.4);

  /// The first day to swipe back to: the oldest entry, or 60 days.
  static CalendarDate firstDay(
    CalendarDate today,
    Iterable<CalendarDate> entries,
  ) {
    var first = today.addDays(-59);
    for (final d in entries) {
      if (d < first) first = d;
    }
    return first;
  }

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: _isInView(0) ? 0 : _centred,
  );

  double get _slot => DayStrip.slot(context, widget.width);

  /// Days run right to left from tomorrow, so today is 1.
  int get _index => widget.selected.daysUntil(widget.today) + 1;

  double get _centred =>
      math.max(0, _index * _slot - (widget.width - _slot) / 2);

  bool _isInView(double offset) =>
      _index * _slot >= offset - 1 &&
      (_index + 1) * _slot <= offset + widget.width + 1;

  @override
  void didUpdateWidget(DayStrip old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected || !_scroll.hasClients) return;
    if (_isInView(_scroll.offset)) return;
    // After the layout, when an older first day has made the row longer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final to = math.min(_centred, _scroll.position.maxScrollExtent);
      if (Motion.reduced(context)) {
        _scroll.jumpTo(to);
      } else {
        _scroll.animateTo(
          to,
          duration: const Duration(milliseconds: 360),
          curve: Motion.settle,
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final first = DayStrip.firstDay(widget.today, widget.totals.keys);
    final height = DayStrip.height(context);
    final amountHeight = 17 * DayStrip._scale(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: DayStrip.maxTextScale,
      child: SizedBox(
        width: widget.width,
        height: height,
        child: ScrollConfiguration(
          // A mouse can drag it too, for the browser preview.
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            reverse: true,
            padding: EdgeInsets.zero,
            itemExtent: _slot,
            itemCount: first.daysUntil(widget.today) + 2,
            itemBuilder: (context, i) {
              final day = widget.today.addDays(1 - i);
              return _Day(
                day: day,
                total: widget.totals[day],
                currency: widget.currency,
                isToday: day == widget.today,
                isFuture: day > widget.today,
                selected: day == widget.selected,
                inPeriod: widget.period?.contains(day) ?? false,
                amountHeight: amountHeight,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onDay(day);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.total,
    required this.currency,
    required this.isToday,
    required this.isFuture,
    required this.selected,
    required this.inPeriod,
    required this.amountHeight,
    required this.onTap,
  });

  final CalendarDate day;
  final DayTotal? total;
  final Currency currency;
  final bool isToday;
  final bool isFuture;
  final bool selected;
  final bool inPeriod;
  final double amountHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spent = total?.spent ?? Money.zero;
    final received = total?.received ?? Money.zero;
    final loading = SkeletonScope.showing(context);
    final moves = Motion.reduced(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final onlyIncome = !spent.isPositive && received.isPositive;
    final amount = spent.isPositive
        ? compactMoney(spent, currency)
        : onlyIncome
        ? '+${compactMoney(received, currency)}'
        : '';
    final strong = selected || isToday;
    return Semantics(
      button: true,
      enabled: !isFuture,
      selected: selected,
      label: AppStrings.dayAmounts(
        isToday ? AppStrings.today : AppStrings.weekdayDate(day),
        spent.isPositive ? spent.format(currency) : null,
        received.isPositive ? received.format(currency) : null,
      ),
      excludeSemantics: true,
      onTap: isFuture ? null : onTap,
      child: Opacity(
        opacity: isFuture ? 0.4 : 1,
        child: PressMotion(
          enabled: !isFuture,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isFuture ? null : onTap,
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    isToday
                        ? AppStrings.today
                        : AppStrings.weekday(day).substring(0, 3),
                    style: HomeSpec.text(
                      context,
                      12,
                      weight: strong ? FontWeight.w800 : FontWeight.w600,
                      color: strong ? HomeSpec.ink(context) : _quiet(context),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: moves,
                  curve: Curves.easeOut,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 3.5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? context.pick(AppColors.navy, AppColors.darkHeaderEnd)
                        : inPeriod
                        ? context.pick(
                            const Color(0xFFDCE7F7),
                            const Color(0xFF2B3A6B),
                          )
                        : context.pick(Colors.white, AppColors.darkCard),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? Colors.transparent
                          : isToday
                          ? HomeSpec.accent(context)
                          : HomeSpec.cardBorder(context),
                      width: isToday && !selected ? 1.5 : 1,
                    ),
                    boxShadow: [
                      if (selected)
                        cssShadow(0, 4, 10, const Color(0x401D3557)),
                    ],
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: moves,
                    style: HomeSpec.text(
                      context,
                      17,
                      weight: FontWeight.w700,
                      color: selected ? Colors.white : HomeSpec.ink(context),
                    ),
                    child: Text('${day.day}'),
                  ),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: amountHeight,
                  // Nothing at all on a day without entries: an empty label
                  // has no size to scale.
                  child: amount.isEmpty && !loading
                      ? null
                      : Bone(
                          width: 26,
                          align: Alignment.center,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              loading && amount.isEmpty ? '0' : amount,
                              style: HomeSpec.text(
                                context,
                                12,
                                weight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: onlyIncome
                                    ? context.pick(
                                        const Color(0xFF1B7F45),
                                        AppColors.darkSuccess,
                                      )
                                    : strong
                                    ? HomeSpec.ink(context)
                                    : _quiet(context),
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

  static Color _quiet(BuildContext context) =>
      context.pick(const Color(0xFF5A6780), AppColors.darkMuted);
}

/// Opens the month calendar, for days further back than you want to swipe.
class DayPickButton extends StatelessWidget {
  const DayPickButton({
    required this.today,
    required this.selected,
    required this.first,
    required this.onDay,
    super.key,
  });

  final CalendarDate today;
  final CalendarDate selected;
  final CalendarDate first;
  final ValueChanged<CalendarDate> onDay;

  Future<void> _pick(BuildContext context) async {
    DateTime at(CalendarDate d) => DateTime(d.year, d.month, d.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: at(selected),
      firstDate: at(first),
      lastDate: at(today),
    );
    if (picked != null) onDay(CalendarDate.fromDateTime(picked));
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: AppStrings.pickDate,
    excludeSemantics: true,
    child: PressMotion(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(context),
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: context.pick(
                  const Color(0xFFDCE7F7),
                  AppColors.darkTrack,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.calendar_month_rounded,
                size: 19,
                color: context.pick(AppColors.navy, AppColors.darkAccent),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The calendar on Home: swipe the days, tap one to open it in Statistics.
class HomeDaysCard extends StatelessWidget {
  const HomeDaysCard({
    required this.today,
    required this.totals,
    required this.currency,
    required this.onDay,
    super.key,
  });

  final CalendarDate today;
  final Map<CalendarDate, DayTotal> totals;
  final Currency currency;
  final ValueChanged<CalendarDate> onDay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 349,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      padding: const EdgeInsets.only(top: 10, bottom: 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 19, right: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.dailySnapshot,
                        style: HomeSpec.text(
                          context,
                          16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppStrings.dailySnapshotHint,
                        style: HomeSpec.text(
                          context,
                          11,
                          color: context.fade(0x99),
                        ),
                      ),
                    ],
                  ),
                ),
                DayPickButton(
                  today: today,
                  selected: today,
                  first: DayStrip.firstDay(today, totals.keys),
                  onDay: onDay,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          DayStrip(
            today: today,
            selected: today,
            totals: totals,
            currency: currency,
            width: 347,
            onDay: onDay,
          ),
        ],
      ),
    );
  }
}
