/// Budget status rules.
library;

import 'constants.dart';
import 'models.dart';
import 'money.dart';
import 'percent.dart';

/// Status for [spent] against [budget].
///
/// - budget of 0 gives noBudget
/// - spent above budget (exact comparison) gives overspending
/// - pctBps at or above [warnBps] gives gettingClose
/// - anything else is onTrack
BudgetStatus statusFor({
  required Money spent,
  required Money budget,
  int warnBps = kDefaultWarnBps,
}) {
  if (budget.minor <= 0) return BudgetStatus.noBudget;
  if (spent.minor > budget.minor) return BudgetStatus.overspending;
  if (pctBps(spent.minor, budget.minor) >= warnBps) {
    return BudgetStatus.gettingClose;
  }
  return BudgetStatus.onTrack;
}

int statusSeverity(BudgetStatus s) {
  switch (s) {
    case BudgetStatus.noBudget:
      return 0;
    case BudgetStatus.onTrack:
      return 1;
    case BudgetStatus.gettingClose:
      return 2;
    case BudgetStatus.overspending:
      return 3;
  }
}

/// The most severe status in [statuses], or noBudget when empty.
BudgetStatus worstStatus(Iterable<BudgetStatus> statuses) {
  var worst = BudgetStatus.noBudget;
  for (final s in statuses) {
    if (statusSeverity(s) > statusSeverity(worst)) worst = s;
  }
  return worst;
}
