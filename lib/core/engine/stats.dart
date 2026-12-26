/// Period statistics: one object feeds the whole Statistics screen.
library;

import 'budget.dart';
import 'calendar.dart';
import 'constants.dart';
import 'models.dart';
import 'money.dart';
import 'percent.dart';
import 'status.dart';

class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.amount,
    required this.shareBps,
  });
  final String categoryId;
  final Money amount;
  final int shareBps;
}

class MemberResult {
  const MemberResult({
    required this.memberId,
    required this.name,
    required this.budget,
    required this.spent,
    required this.pctBps,
    required this.left,
    required this.over,
    required this.status,
    required this.topCategoryId,
  });
  final String memberId;
  final String name;
  final Money budget;
  final Money spent;
  final int pctBps;

  /// Budget minus spent, never below zero.
  final Money left;

  /// Spent minus budget when over a real budget, otherwise zero.
  final Money over;
  final BudgetStatus status;

  /// Category with the largest total, or null when nothing was spent.
  final String? topCategoryId;

  /// Width of the progress bar fill in basis points, capped at 100%.
  int get fillBps => pctBps > kBpsFull ? kBpsFull : pctBps;
}

class Snapshot {
  const Snapshot({
    required this.planned,
    required this.spent,
    required this.remaining,
    required this.pctBps,
    required this.status,
  });
  final Money planned;
  final Money spent;

  /// Planned minus spent. Can be negative.
  final Money remaining;
  final int pctBps;
  final BudgetStatus status;

  int get fillBps => pctBps > kBpsFull ? kBpsFull : pctBps;
}

/// Which Athena message template to use and the values for its placeholders.
class AthenaMessageRef {
  const AthenaMessageRef({
    required this.key,
    required this.memberId,
    required this.status,
    required this.pctBps,
    required this.spent,
    required this.budget,
    required this.left,
    required this.over,
  });
  final String key;
  final String memberId;
  final BudgetStatus status;
  final int pctBps;
  final Money spent;
  final Money budget;
  final Money left;
  final Money over;
}

class PeriodStats {
  const PeriodStats({
    required this.period,
    required this.scope,
    required this.categories,
    required this.totalSpent,
    required this.members,
    required this.snapshot,
    required this.worstStatus,
    required this.athena,
  });
  final Period period;
  final Scope scope;
  final List<CategoryTotal> categories;
  final Money totalSpent;
  final List<MemberResult> members;
  final Snapshot snapshot;
  final BudgetStatus worstStatus;
  final AthenaMessageRef athena;
}

int _order(Map<String, int> order, String id) =>
    order[id] ?? kUnknownCategoryOrder;

bool _before(Map<String, int> order, String a, String b) {
  final oa = _order(order, a);
  final ob = _order(order, b);
  if (oa != ob) return oa < ob;
  return a.compareTo(b) < 0;
}

/// Category totals and shares. Known categories always appear (zeros
/// included) in sort order, then any unknown category ids. Shares use the
/// largest remainder method so they total exactly 10000 bps, or 0.
List<CategoryTotal> categoryBreakdown(
  Iterable<LedgerEntry> entries,
  List<Category> categories,
) {
  final sums = <String, int>{};
  for (final e in entries) {
    sums[e.categoryId] = (sums[e.categoryId] ?? 0) + e.amount.minor;
  }
  final known = [...categories]
    ..sort((a, b) {
      final bySort = a.sortOrder.compareTo(b.sortOrder);
      return bySort != 0 ? bySort : a.id.compareTo(b.id);
    });
  final ids = <String>[for (final c in known) c.id];
  final extra = sums.keys.where((k) => !ids.contains(k)).toList()..sort();
  ids.addAll(extra);
  final amounts = [for (final id in ids) sums[id] ?? 0];
  final shares = largestRemainderShares(amounts);
  return [
    for (var i = 0; i < ids.length; i++)
      CategoryTotal(
        categoryId: ids[i],
        amount: Money(amounts[i]),
        shareBps: shares[i],
      ),
  ];
}

/// Largest category total in [rows]. Ties go to the lowest sort order.
String? topCategory(List<LedgerEntry> rows, Map<String, int> order) {
  final sums = <String, int>{};
  for (final e in rows) {
    sums[e.categoryId] = (sums[e.categoryId] ?? 0) + e.amount.minor;
  }
  String? best;
  var bestAmount = 0;
  for (final id in sums.keys) {
    final a = sums[id]!;
    if (a <= 0) continue;
    if (best == null ||
        a > bestAmount ||
        (a == bestAmount && _before(order, id, best))) {
      best = id;
      bestAmount = a;
    }
  }
  return best;
}

String _athenaKey(BudgetStatus s) {
  switch (s) {
    case BudgetStatus.noBudget:
      return 'athena.noBudget';
    case BudgetStatus.onTrack:
      return 'athena.onTrack';
    case BudgetStatus.gettingClose:
      return 'athena.gettingClose';
    case BudgetStatus.overspending:
      return 'athena.overspending';
  }
}

/// Everything the Statistics screen shows for one period and scope.
///
/// The per-member results are the source of truth. The category breakdown,
/// the snapshot, and the worst status are all derived from them, so the
/// cards can never disagree. The period is the one around [on], or today.
PeriodStats periodStats(
  EngineData data,
  PeriodType type,
  Scope scope, {
  CalendarDate? on,
}) {
  final period = Period.containing(
    type,
    on ?? data.anchor,
    weekStartsOn: data.weekStartsOn,
  );
  final members = data.membersFor(scope);
  final memberIds = {for (final m in members) m.id};
  final order = data.categoryOrder;

  final entries = data.expenses
      .where(
        (e) =>
            period.contains(e.date) &&
            memberIds.contains(e.ownerId) &&
            inScope(
              ownerId: e.ownerId,
              visibility: e.visibility,
              scope: scope,
              me: data.currentUserId,
            ),
      )
      .toList();

  final results = <MemberResult>[];
  for (final m in members) {
    final rows = entries.where((e) => e.ownerId == m.id).toList();
    final spent = Money.sum(rows.map((e) => e.amount));
    final budget = resolveBudget(
      period: period,
      ownerId: m.id,
      budgets: data.budgets,
      scope: scope,
    );
    final hasBudget = budget.isPositive;
    results.add(
      MemberResult(
        memberId: m.id,
        name: m.name,
        budget: budget,
        spent: spent,
        pctBps: pctBps(spent.minor, budget.minor),
        left: budget > spent ? budget - spent : Money.zero,
        over: hasBudget && spent > budget ? spent - budget : Money.zero,
        status: statusFor(spent: spent, budget: budget, warnBps: data.warnBps),
        topCategoryId: topCategory(rows, order),
      ),
    );
  }

  final planned = Money.sum(results.map((r) => r.budget));
  final spentTotal = Money.sum(results.map((r) => r.spent));
  final snapshot = Snapshot(
    planned: planned,
    spent: spentTotal,
    remaining: planned - spentTotal,
    pctBps: pctBps(spentTotal.minor, planned.minor),
    status: statusFor(
      spent: spentTotal,
      budget: planned,
      warnBps: data.warnBps,
    ),
  );

  // Athena speaks to the member with the highest pctBps. Ties go to me.
  var pick = results.first;
  for (final r in results) {
    if (r.pctBps > pick.pctBps ||
        (r.pctBps == pick.pctBps && r.memberId == data.currentUserId)) {
      pick = r;
    }
  }

  return PeriodStats(
    period: period,
    scope: scope,
    categories: categoryBreakdown(entries, data.categories),
    totalSpent: spentTotal,
    members: results,
    snapshot: snapshot,
    worstStatus: worstStatus(results.map((r) => r.status)),
    athena: AthenaMessageRef(
      key: _athenaKey(pick.status),
      memberId: pick.memberId,
      status: pick.status,
      pctBps: pick.pctBps,
      spent: pick.spent,
      budget: pick.budget,
      left: pick.left,
      over: pick.over,
    ),
  );
}
