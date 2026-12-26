/// The budget Home counts down, and the savings that grow when its day, week
/// or month ends. Nothing here is stored: it all follows from the entries.
library;

import 'budget.dart';
import 'calendar.dart';
import 'models.dart';
import 'money.dart';

/// The day, week or month Home counts in: the one chosen for the newest
/// budget in [scope]. A month while there is no budget.
PeriodType budgetPeriodType(EngineData data, Scope scope) {
  Budget? newest;
  for (final b in data.budgets) {
    if (!inScope(
      ownerId: b.ownerId,
      visibility: b.visibility,
      scope: scope,
      me: data.currentUserId,
    )) {
      continue;
    }
    if (newest == null || _added(b) > _added(newest)) newest = b;
  }
  return newest?.period ?? PeriodType.monthly;
}

int _added(Budget b) => b.createdAt?.millisecondsSinceEpoch ?? 0;

/// What everyone in [scope] may spend in [period] together.
Money budgetIn(EngineData data, Scope scope, Period period) => Money.sum(
  data
      .membersFor(scope)
      .map(
        (m) => resolveBudget(
          period: period,
          ownerId: m.id,
          budgets: data.budgets,
          scope: scope,
        ),
      ),
);

class Savings {
  const Savings({required this.total, required this.joining, this.lastMonth});

  /// TOTAL BALANCE: what was left when the last period ended. Spending more
  /// than came in since then comes off at once, so it never shows money that
  /// is already gone. Can be negative.
  final Money total;

  /// What is left of the money that came in this period. It joins [total]
  /// when the period ends. Never negative.
  final Money joining;

  /// Income minus expenses in the calendar month before this one, or null
  /// when nothing was recorded then.
  final Money? lastMonth;

  /// All the money there is right now.
  Money get money => total + joining;
}

/// The savings in [scope] while [period] is running.
Savings savingsIn(EngineData data, Scope scope, Period period) {
  bool counts(LedgerEntry e) => inScope(
    ownerId: e.ownerId,
    visibility: e.visibility,
    scope: scope,
    me: data.currentUserId,
  );
  final income = data.income.where(counts).toList();
  final expenses = data.expenses.where(counts).toList();
  Money sum(Iterable<LedgerEntry> rows) => Money.sum(rows.map((e) => e.amount));

  final goals = {for (final g in data.goals) g.id: g};
  final toGoals = data.contributions.where(
    (c) => scope == Scope.mine
        ? c.userId == data.currentUserId
        : goals[c.goalId]?.visibility == RowVisibility.shared,
  );

  // Money put into a goal has left the balance too.
  Money left(bool Function(CalendarDate) on) =>
      sum(income.where((e) => on(e.date))) -
      sum(expenses.where((e) => on(e.date))) -
      Money.sum(toGoals.where((c) => on(c.date)).map((c) => c.amount));

  final all = left((_) => true);
  final now = left((d) => d >= period.start);
  final joining = now.isPositive ? now : Money.zero;

  final before = Period.containing(
    PeriodType.monthly,
    CalendarDate(data.anchor.year, data.anchor.month, 1).addDays(-1),
  );
  final cameIn = income.where((e) => before.contains(e.date)).toList();
  final wentOut = expenses.where((e) => before.contains(e.date)).toList();

  return Savings(
    total: all - joining,
    joining: joining,
    lastMonth: cameIn.isEmpty && wentOut.isEmpty
        ? null
        : sum(cameIn) - sum(wentOut),
  );
}
