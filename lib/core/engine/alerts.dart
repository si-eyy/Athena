/// Budget alert events (Section 6.6).
library;

import 'calendar.dart';
import 'models.dart';

enum AlertLevel { none, warn, over }

AlertLevel alertLevelOf(BudgetStatus s) {
  switch (s) {
    case BudgetStatus.gettingClose:
      return AlertLevel.warn;
    case BudgetStatus.overspending:
      return AlertLevel.over;
    case BudgetStatus.noBudget:
    case BudgetStatus.onTrack:
      return AlertLevel.none;
  }
}

class BudgetEvent {
  const BudgetEvent({
    required this.userId,
    required this.periodType,
    required this.periodStart,
    required this.level,
    required this.pctBps,
  });
  final String userId;
  final PeriodType periodType;
  final CalendarDate periodStart;
  final AlertLevel level;
  final int pctBps;

  /// Once per user, period, and level. Resets with the next period.
  String get dedupeKey =>
      '$userId:${periodType.name}:$periodStart:${level.name}';
}

/// Events raised when a refresh moves [previous] up to [next] across the
/// warning line or across 100%. A jump over both lines raises only the
/// higher level. Keys already in [firedKeys] are skipped.
List<BudgetEvent> detectBudgetEvents({
  required String userId,
  required Period period,
  required BudgetStatus previous,
  required BudgetStatus next,
  required int nextPctBps,
  Set<String> firedKeys = const {},
}) {
  final from = alertLevelOf(previous);
  final to = alertLevelOf(next);
  if (to.index <= from.index || to == AlertLevel.none) return const [];
  final event = BudgetEvent(
    userId: userId,
    periodType: period.type,
    periodStart: period.start,
    level: to,
    pctBps: nextPctBps,
  );
  if (firedKeys.contains(event.dedupeKey)) return const [];
  return [event];
}
