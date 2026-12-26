import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('empty state', () {
    test('everything is zero and lists are empty', () {
      final h = homeSummary(data(), Scope.mine);
      expect(h.income, Money.zero);
      expect(h.expenses, Money.zero);
      expect(h.balance, Money.zero);
      expect(h.savings.money, Money.zero);
      expect(h.monthSpent, Money.zero);
      expect(h.paymentDue, isNull);
      expect(h.unpaidToPayTotal, Money.zero);
      expect(h.goals, isEmpty);
      expect(h.recent, isEmpty);
      expect(h.progress.source, ProgressSource.none);
      expect(h.progress.pctBps, 0);
      expect(h.categories.length, 7);
      expect(h.categories.every((c) => c.shareBps == 0), isTrue);
    });
  });

  group('balances', () {
    test('monthly figures only count this month', () {
      final h = homeSummary(
        data(
          income: [
            entry('i1', 100000, date: '2026-10-02'),
            entry('i0', 50000, date: '2026-09-30'),
          ],
          expenses: [
            entry('e1', 30000, date: '2026-10-05'),
            entry('e0', 10000, date: '2026-09-15'),
          ],
        ),
        Scope.mine,
      );
      expect(h.income, const Money(100000));
      expect(h.expenses, const Money(30000));
      expect(h.balance, const Money(70000));
      // The money left is all time: 150000 - 40000.
      expect(h.savings.money, const Money(110000));
    });

    test('contributions lower the money left, withdrawals raise it', () {
      final g = const Goal(
        id: 'g',
        ownerId: 'me',
        name: 'Phone',
        target: Money(100000),
        visibility: RowVisibility.private,
      );
      final h = homeSummary(
        data(
          income: [entry('i', 100000)],
          expenses: [entry('e', 30000)],
          goals: [g],
          contributions: [
            GoalContribution(
              id: 'c1',
              goalId: 'g',
              userId: 'me',
              amount: const Money(20000),
              date: d('2026-10-10'),
            ),
            GoalContribution(
              id: 'c2',
              goalId: 'g',
              userId: 'me',
              amount: const Money(-5000),
              date: d('2026-10-11'),
            ),
          ],
        ),
        Scope.mine,
      );
      expect(h.savings.money, const Money(55000)); // 100000-30000-15000
    });

    test('the money left can go negative', () {
      final h = homeSummary(data(expenses: [entry('e', 5000)]), Scope.mine);
      expect(h.savings.money, const Money(-5000));
      expect(h.savings.money.isNegative, isTrue);
    });

    test('scope ours counts shared rows only', () {
      final h = homeSummary(
        data(
          members: const [
            Member(id: 'me', name: 'A'),
            Member(id: 'p', name: 'B'),
          ],
          income: [
            entry('i1', 100000, vis: RowVisibility.shared),
            entry('i2', 77777, owner: 'p'),
          ],
          expenses: [
            entry('e1', 20000, owner: 'p', vis: RowVisibility.shared),
            entry('e2', 55555),
          ],
        ),
        Scope.ours,
      );
      expect(h.income, const Money(100000));
      expect(h.expenses, const Money(20000));
      expect(h.savings.money, const Money(80000));
    });
  });

  group('monthly spending progress line', () {
    test('uses the month budget when there is one', () {
      final h = homeSummary(
        data(
          expenses: [entry('e', 25000)],
          budgets: [budget('b', 100000, PeriodType.monthly)],
        ),
        Scope.mine,
      );
      expect(h.progress.source, ProgressSource.budget);
      expect(h.progress.total, const Money(100000));
      expect(h.progress.pctBps, 2500);
    });

    test('falls back to income when there is no budget', () {
      final h = homeSummary(
        data(income: [entry('i', 200000)], expenses: [entry('e', 50000)]),
        Scope.mine,
      );
      expect(h.progress.source, ProgressSource.income);
      expect(h.progress.pctBps, 2500);
    });

    test('bar fill is capped at 100%', () {
      final h = homeSummary(
        data(
          expenses: [entry('e', 300000)],
          budgets: [budget('b', 100000, PeriodType.monthly)],
        ),
        Scope.mine,
      );
      expect(h.progress.pctBps, 30000);
      expect(h.progress.fillBps, 10000);
    });
  });

  group('payment due', () {
    ToPayItem item(String id, String due, {bool paid = false}) => ToPayItem(
      id: id,
      ownerId: 'me',
      name: id,
      amount: const Money(1000),
      dueDate: d(due),
      visibility: RowVisibility.private,
      paidAt: paid ? DateTime.utc(2026, 10, 1) : null,
    );

    test('overdue items come first, then upcoming', () {
      final due = nextPaymentDue(
        data(
          toPay: [
            item('later', '2026-10-25'),
            item('overdue', '2026-10-01'),
            item('paid', '2026-09-01', paid: true),
          ],
        ),
        Scope.mine,
      );
      expect(due!.item.id, 'overdue');
      expect(due.isOverdue, isTrue);
    });

    test('none due gives null', () {
      expect(nextPaymentDue(data(), Scope.mine), isNull);
      expect(
        nextPaymentDue(
          data(toPay: [item('paid', '2026-10-25', paid: true)]),
          Scope.mine,
        ),
        isNull,
      );
    });

    test('unpaid items never reduce the balance', () {
      final h = homeSummary(data(toPay: [item('a', '2026-10-25')]), Scope.mine);
      expect(h.savings.money, Money.zero);
      expect(h.unpaidToPayTotal, const Money(1000));
    });
  });

  group('goals', () {
    const goal = Goal(
      id: 'g',
      ownerId: 'me',
      name: 'Laptop',
      target: Money(100000),
      visibility: RowVisibility.private,
    );
    GoalContribution contrib(int minor) => GoalContribution(
      id: 'c$minor',
      goalId: 'g',
      userId: 'me',
      amount: Money(minor),
      date: d('2026-10-10'),
    );

    test('progress, remaining and completed', () {
      final part = goalProgress(
        data(goals: [goal], contributions: [contrib(25000)]),
        Scope.mine,
      ).single;
      expect(part.current, const Money(25000));
      expect(part.remaining, const Money(75000));
      expect(part.progressBps, 2500);
      expect(part.completed, isFalse);

      final done = goalProgress(
        data(goals: [goal], contributions: [contrib(150000)]),
        Scope.mine,
      ).single;
      expect(done.progressBps, 10000);
      expect(done.remaining, Money.zero);
      expect(done.completed, isTrue);
    });

    test('a goal with no contributions starts at zero', () {
      final g = goalProgress(data(goals: [goal]), Scope.mine).single;
      expect(g.progressBps, 0);
      expect(g.completed, isFalse);
    });
  });

  group('recent transactions', () {
    test('newest date first, then newest created_at', () {
      final rows = recentTransactions(
        data(
          expenses: [
            entry('old', 100, date: '2026-10-01'),
            entry(
              'a',
              100,
              date: '2026-10-10',
              createdAt: DateTime.utc(2026, 10, 10, 8),
            ),
            entry(
              'b',
              100,
              date: '2026-10-10',
              createdAt: DateTime.utc(2026, 10, 10, 9),
            ),
          ],
          income: [entry('inc', 100, date: '2026-10-12')],
        ),
        Scope.mine,
      );
      expect([for (final r in rows) r.entry.id], ['inc', 'b', 'a', 'old']);
    });

    test('expenses are negative and income positive', () {
      final rows = recentTransactions(
        data(expenses: [entry('e', 500)], income: [entry('i', 700)]),
        Scope.mine,
      );
      final byId = {for (final r in rows) r.entry.id: r};
      expect(byId['e']!.signed, const Money(-500));
      expect(byId['i']!.signed, const Money(700));
    });

    test('member filter and limit', () {
      final rows = recentTransactions(
        data(
          members: const [
            Member(id: 'me', name: 'A'),
            Member(id: 'p', name: 'B'),
          ],
          expenses: [
            entry('a', 1, vis: RowVisibility.shared),
            entry('b', 1, owner: 'p', vis: RowVisibility.shared),
            entry('c', 1, owner: 'p', vis: RowVisibility.shared),
          ],
        ),
        Scope.ours,
        memberFilter: 'p',
        limit: 1,
      );
      expect(rows.length, 1);
      expect(rows.single.entry.ownerId, 'p');
    });
  });
}
