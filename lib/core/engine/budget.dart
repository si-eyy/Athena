/// Budget resolution (Section 6.4).
library;

import 'calendar.dart';
import 'models.dart';
import 'money.dart';

Money? _direct(PeriodType type, List<Budget> own) {
  final ofType = own.where((b) => b.period == type).toList();
  if (ofType.isEmpty) return null;
  final overall = ofType.where((b) => b.categoryId == null).toList();
  if (overall.isNotEmpty) {
    overall.sort((a, b) {
      final at = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bt = b.createdAt?.millisecondsSinceEpoch ?? 0;
      final byTime = bt.compareTo(at);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });
    return overall.first.amount;
  }
  return Money.sum(ofType.map((b) => b.amount));
}

/// value * n / d rounded half-up, integers only.
int _scale(int minor, int n, int d) => (2 * minor * n + d) ~/ (2 * d);

Money _convert(Money amount, PeriodType from, PeriodType to, int dim) {
  if (from == to) return amount;
  int n;
  int d;
  if (from == PeriodType.monthly && to == PeriodType.daily) {
    n = 1;
    d = dim;
  } else if (from == PeriodType.monthly && to == PeriodType.weekly) {
    n = 7;
    d = dim;
  } else if (from == PeriodType.weekly && to == PeriodType.daily) {
    n = 1;
    d = 7;
  } else if (from == PeriodType.weekly && to == PeriodType.monthly) {
    n = dim;
    d = 7;
  } else if (from == PeriodType.daily && to == PeriodType.weekly) {
    n = 7;
    d = 1;
  } else {
    n = dim;
    d = 1;
  }
  return Money(_scale(amount.minor, n, d));
}

/// Budget for [ownerId] over [period].
///
/// 1. Direct budgets of the same period type: an overall budget wins,
///    otherwise the category budgets are summed.
/// 2. Otherwise derive from monthly, then weekly, then daily.
/// 3. Otherwise zero (status noBudget).
///
/// In scope `ours` only shared budgets count. Conversions use the number of
/// days in the month that contains the period start.
Money resolveBudget({
  required Period period,
  required String ownerId,
  required List<Budget> budgets,
  required Scope scope,
}) {
  final own = budgets
      .where(
        (b) =>
            b.ownerId == ownerId &&
            (scope == Scope.mine || b.visibility == RowVisibility.shared),
      )
      .toList();

  final direct = _direct(period.type, own);
  if (direct != null) return direct;

  const sources = [PeriodType.monthly, PeriodType.weekly, PeriodType.daily];
  for (final source in sources) {
    if (source == period.type) continue;
    final v = _direct(source, own);
    if (v != null) {
      return _convert(v, source, period.type, period.daysInStartMonth);
    }
  }
  return Money.zero;
}
