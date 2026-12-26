/// Home and Wallet figures (Section 6.3).
library;

import 'budget.dart';
import 'calendar.dart';
import 'constants.dart';
import 'models.dart';
import 'money.dart';
import 'percent.dart';
import 'stats.dart';

enum ProgressSource { budget, income, none }

/// The thin progress line under the Monthly Spending card.
class ProgressLine {
  const ProgressLine({
    required this.spent,
    required this.total,
    required this.source,
    required this.pctBps,
  });
  final Money spent;
  final Money total;
  final ProgressSource source;
  final int pctBps;

  int get fillBps => pctBps > kBpsFull ? kBpsFull : pctBps;
}

class PaymentDue {
  const PaymentDue({required this.item, required this.isOverdue});
  final ToPayItem item;
  final bool isOverdue;
}

class GoalProgress {
  const GoalProgress({
    required this.goal,
    required this.current,
    required this.remaining,
    required this.progressBps,
    required this.completed,
  });
  final Goal goal;
  final Money current;
  final Money remaining;
  final int progressBps;
  final bool completed;
}

class TransactionRow {
  const TransactionRow({required this.entry, required this.isExpense});
  final LedgerEntry entry;
  final bool isExpense;

  /// Negative for expenses, positive for income.
  Money get signed => isExpense ? -entry.amount : entry.amount;
}

class HomeSummary {
  const HomeSummary({
    required this.month,
    required this.income,
    required this.expenses,
    required this.balance,
    required this.totalBalance,
    required this.categories,
    required this.monthSpent,
    required this.progress,
    required this.paymentDue,
    required this.unpaidToPayTotal,
    required this.goals,
    required this.recent,
    this.lastExpense,
  });
  final Period month;

  /// Income this month in scope.
  final Money income;

  /// Expenses this month in scope.
  final Money expenses;

  /// Income minus expenses this month. The BALANCE stat card.
  final Money balance;

  /// All-time income minus expenses minus goal contributions. Can be negative.
  final Money totalBalance;
  final List<CategoryTotal> categories;
  final Money monthSpent;
  final ProgressLine progress;
  final PaymentDue? paymentDue;

  /// Information only. Unpaid items never reduce the balance.
  final Money unpaidToPayTotal;
  final List<GoalProgress> goals;
  final List<TransactionRow> recent;

  /// The newest expense counted in [expenses].
  final LedgerEntry? lastExpense;
}

bool _entryInScope(LedgerEntry e, EngineData data, Scope scope) => inScope(
  ownerId: e.ownerId,
  visibility: e.visibility,
  scope: scope,
  me: data.currentUserId,
);

int _ts(LedgerEntry e) => e.createdAt?.millisecondsSinceEpoch ?? 0;

/// Date newest first, then created_at newest first, then id for stability.
List<TransactionRow> recentTransactions(
  EngineData data,
  Scope scope, {
  String? memberFilter,
  int? limit,
}) {
  final rows = <TransactionRow>[
    for (final e in data.expenses)
      if (_entryInScope(e, data, scope) &&
          (memberFilter == null || e.ownerId == memberFilter))
        TransactionRow(entry: e, isExpense: true),
    for (final e in data.income)
      if (_entryInScope(e, data, scope) &&
          (memberFilter == null || e.ownerId == memberFilter))
        TransactionRow(entry: e, isExpense: false),
  ];
  rows.sort((a, b) {
    final byDate = b.entry.date.compareTo(a.entry.date);
    if (byDate != 0) return byDate;
    final byTime = _ts(b.entry).compareTo(_ts(a.entry));
    if (byTime != 0) return byTime;
    return b.entry.id.compareTo(a.entry.id);
  });
  if (limit != null && rows.length > limit) return rows.sublist(0, limit);
  return rows;
}

/// Earliest unpaid to-pay item in scope. Overdue items come first because
/// they have the earliest dates. Null when nothing is due.
PaymentDue? nextPaymentDue(EngineData data, Scope scope) {
  final open = data.toPayItems
      .where(
        (t) =>
            !t.isPaid &&
            inScope(
              ownerId: t.ownerId,
              visibility: t.visibility,
              scope: scope,
              me: data.currentUserId,
            ),
      )
      .toList();
  if (open.isEmpty) return null;
  open.sort((a, b) {
    final byDue = a.dueDate.compareTo(b.dueDate);
    if (byDue != 0) return byDue;
    final byName = a.name.compareTo(b.name);
    return byName != 0 ? byName : a.id.compareTo(b.id);
  });
  final first = open.first;
  return PaymentDue(item: first, isOverdue: first.dueDate < data.anchor);
}

/// Goal progress for goals in scope.
List<GoalProgress> goalProgress(EngineData data, Scope scope) {
  final goals = data.goals.where(
    (g) => inScope(
      ownerId: g.ownerId,
      visibility: g.visibility,
      scope: scope,
      me: data.currentUserId,
    ),
  );
  return [
    for (final g in goals)
      () {
        final current = Money.sum(
          data.contributions
              .where((c) => c.goalId == g.id)
              .map((c) => c.amount),
        );
        final remaining = g.target > current ? g.target - current : Money.zero;
        var bps = pctBps(current.minor, g.target.minor);
        if (bps > kBpsFull) bps = kBpsFull;
        return GoalProgress(
          goal: g,
          current: current,
          remaining: remaining,
          progressBps: bps,
          completed: g.target.isPositive && current >= g.target,
        );
      }(),
  ];
}

/// Total balance in scope: all-time income minus expenses minus contributions.
Money totalBalance(EngineData data, Scope scope) {
  final income = Money.sum(
    data.income
        .where((e) => _entryInScope(e, data, scope))
        .map((e) => e.amount),
  );
  final expenses = Money.sum(
    data.expenses
        .where((e) => _entryInScope(e, data, scope))
        .map((e) => e.amount),
  );
  final goalsById = {for (final g in data.goals) g.id: g};
  final contributed = Money.sum(
    data.contributions
        .where((c) {
          if (scope == Scope.mine) return c.userId == data.currentUserId;
          final g = goalsById[c.goalId];
          return g != null && g.visibility == RowVisibility.shared;
        })
        .map((c) => c.amount),
  );
  return income - expenses - contributed;
}

/// Everything on the Home and Wallet screens for [scope].
HomeSummary homeSummary(EngineData data, Scope scope, {int? recentLimit}) {
  final month = Period.containing(
    PeriodType.monthly,
    data.anchor,
    weekStartsOn: data.weekStartsOn,
  );
  final monthExpenses = data.expenses
      .where((e) => month.contains(e.date) && _entryInScope(e, data, scope))
      .toList();
  final monthIncome = data.income
      .where((e) => month.contains(e.date) && _entryInScope(e, data, scope))
      .toList();

  final income = Money.sum(monthIncome.map((e) => e.amount));
  final expenses = Money.sum(monthExpenses.map((e) => e.amount));

  final monthBudget = Money.sum(
    data
        .membersFor(scope)
        .map(
          (m) => resolveBudget(
            period: month,
            ownerId: m.id,
            budgets: data.budgets,
            scope: scope,
          ),
        ),
  );

  final ProgressLine progress;
  if (monthBudget.isPositive) {
    progress = ProgressLine(
      spent: expenses,
      total: monthBudget,
      source: ProgressSource.budget,
      pctBps: pctBps(expenses.minor, monthBudget.minor),
    );
  } else if (income.isPositive) {
    progress = ProgressLine(
      spent: expenses,
      total: income,
      source: ProgressSource.income,
      pctBps: pctBps(expenses.minor, income.minor),
    );
  } else {
    progress = ProgressLine(
      spent: expenses,
      total: Money.zero,
      source: ProgressSource.none,
      pctBps: 0,
    );
  }

  final unpaid = Money.sum(
    data.toPayItems
        .where(
          (t) =>
              !t.isPaid &&
              inScope(
                ownerId: t.ownerId,
                visibility: t.visibility,
                scope: scope,
                me: data.currentUserId,
              ),
        )
        .map((t) => t.amount),
  );

  final rows = recentTransactions(data, scope);
  LedgerEntry? lastExpense;
  for (final row in rows) {
    if (row.isExpense && month.contains(row.entry.date)) {
      lastExpense = row.entry;
      break;
    }
  }

  return HomeSummary(
    month: month,
    income: income,
    expenses: expenses,
    balance: income - expenses,
    totalBalance: totalBalance(data, scope),
    categories: categoryBreakdown(monthExpenses, data.categories),
    monthSpent: expenses,
    progress: progress,
    paymentDue: nextPaymentDue(data, scope),
    unpaidToPayTotal: unpaid,
    goals: goalProgress(data, scope),
    recent: recentLimit == null ? rows : rows.take(recentLimit).toList(),
    lastExpense: lastExpense,
  );
}
