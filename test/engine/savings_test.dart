import 'package:athena/core/engine/engine.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Budget _at(String id, int minor, PeriodType type, int day) => Budget(
  id: id,
  ownerId: 'me',
  amount: Money(minor),
  period: type,
  visibility: RowVisibility.private,
  createdAt: DateTime(2026, 10, day),
);

HomeSummary _on(
  String day, {
  List<LedgerEntry> income = const [],
  List<LedgerEntry> expenses = const [],
  List<Budget> budgets = const [],
  List<Goal> goals = const [],
  List<GoalContribution> contributions = const [],
}) => homeSummary(
  data(
    anchor: day,
    income: income,
    expenses: expenses,
    budgets: budgets,
    goals: goals,
    contributions: contributions,
  ),
  Scope.mine,
);

void main() {
  group('BALANCE is what is left of the budget', () {
    // 2026-10-18 is a Sunday: the last day of its week.
    final spent = [
      entry('today', 23000, date: '2026-10-18'),
      entry('week', 50000, date: '2026-10-12'),
      entry('month', 100000, date: '2026-10-02'),
    ];

    test('today, this week or this month, as the budget says', () {
      HomeSummary with_(PeriodType type, int budget) => _on(
        '2026-10-18',
        income: [entry('i', 1150000, date: '2026-10-01')],
        expenses: spent,
        budgets: [_at('b', budget, type, 1)],
      );

      final day = with_(PeriodType.daily, 29000);
      expect(day.budgetLeft, const Money(6000));
      expect(day.periodExpenses, const Money(23000));
      expect(day.budgetStatus, BudgetStatus.gettingClose);

      final week = with_(PeriodType.weekly, 200000);
      expect(week.budgetLeft, const Money(127000));
      expect(week.budgetStatus, BudgetStatus.onTrack);

      final month = with_(PeriodType.monthly, 900000);
      expect(month.budgetLeft, const Money(727000));
      expect(month.periodIncome, const Money(1150000));
    });

    test('income does not change it, and going over shows how much', () {
      final h = _on(
        '2026-10-18',
        income: [entry('i', 9999999)],
        expenses: spent,
        budgets: [_at('b', 20000, PeriodType.daily, 1)],
      );
      expect(h.budgetLeft, const Money(-3000));
      expect(h.budgetStatus, BudgetStatus.overspending);
    });

    test('the newest budget chooses the period', () {
      final h = _on(
        '2026-10-18',
        budgets: [
          _at('new', 30000, PeriodType.daily, 9),
          _at('old', 900000, PeriodType.monthly, 1),
        ],
      );
      expect(h.period.type, PeriodType.daily);
      expect(h.budget, const Money(30000));
    });

    test('with no budget there is nothing to count down', () {
      final h = _on('2026-10-18', income: [entry('i', 5000)]);
      expect(h.budgetStatus, BudgetStatus.noBudget);
      expect(h.period.type, PeriodType.monthly);
    });

    test('a private budget is not the shared one', () {
      final both = data(budgets: [_at('b', 1000, PeriodType.daily, 1)]);
      expect(homeSummary(both, Scope.mine).budget, const Money(1000));
      expect(homeSummary(both, Scope.ours).budget, Money.zero);
      expect(homeSummary(both, Scope.ours).period.type, PeriodType.monthly);
    });
  });

  group('TOTAL BALANCE is savings', () {
    final income = [entry('i', 1150000, date: '2026-10-01')];
    final expenses = [entry('e', 430500, date: '2026-10-10')];

    test('what is left waits, then joins when the month ends', () {
      final last = _on('2026-10-31', income: income, expenses: expenses);
      expect(last.savings.total, Money.zero);
      expect(last.savings.joining, const Money(719500));
      expect(last.savings.lastMonth, isNull);

      final next = _on('2026-11-01', income: income, expenses: expenses);
      expect(next.savings.total, const Money(719500));
      expect(next.savings.joining, Money.zero);
      expect(next.savings.lastMonth, const Money(719500));
    });

    test('with a daily budget it joins the next day', () {
      Savings on(String day) => _on(
        day,
        income: [entry('i', 60000, date: '2026-10-17')],
        expenses: [entry('e', 23000, date: '2026-10-17')],
        budgets: [_at('b', 40000, PeriodType.daily, 1)],
      ).savings;
      expect(on('2026-10-17').total, Money.zero);
      expect(on('2026-10-17').joining, const Money(37000));
      expect(on('2026-10-18').total, const Money(37000));
      expect(on('2026-10-18').joining, Money.zero);
    });

    test('with a weekly budget it joins on Monday', () {
      Savings on(String day) => _on(
        day,
        income: [entry('i', 300000, date: '2026-10-12')],
        expenses: [entry('e', 100000, date: '2026-10-15')],
        budgets: [_at('b', 200000, PeriodType.weekly, 1)],
      ).savings;
      expect(on('2026-10-18').total, Money.zero); // Sunday
      expect(on('2026-10-19').total, const Money(200000)); // Monday
    });

    test('spending more than came in comes off the savings at once', () {
      final h = _on(
        '2026-11-03',
        income: income,
        expenses: [
          ...expenses,
          entry('n', 20000, date: '2026-11-02'),
        ],
      );
      expect(h.savings.total, const Money(699500));
      expect(h.savings.joining, Money.zero);
      expect(h.savings.money, const Money(699500));
    });

    test('money put into a goal has left the balance', () {
      const goal = Goal(
        id: 'g',
        ownerId: 'me',
        name: 'Phone',
        target: Money(500000),
        visibility: RowVisibility.private,
      );
      Savings saving(int minor) => _on(
        '2026-11-03',
        income: [
          ...income,
          entry('n', 100000, date: '2026-11-01'),
        ],
        expenses: expenses,
        goals: const [goal],
        contributions: [
          GoalContribution(
            id: 'c',
            goalId: 'g',
            userId: 'me',
            amount: Money(minor),
            date: d('2026-11-02'),
          ),
        ],
      ).savings;
      // From this month's money first, then from the savings.
      expect(saving(40000).joining, const Money(60000));
      expect(saving(40000).total, const Money(719500));
      expect(saving(150000).joining, Money.zero);
      expect(saving(150000).total, const Money(669500));
      // What was saved last month stays what it was.
      expect(saving(150000).lastMonth, const Money(719500));
    });

    test('nothing is ever lost or counted twice', () {
      for (final type in PeriodType.values) {
        for (var day = 1; day <= 31; day++) {
          final s = _on(
            '2026-10-${day.toString().padLeft(2, '0')}',
            income: [
              entry('a', 50000, date: '2026-09-20'),
              entry('b', 70000, date: '2026-10-05'),
              entry('c', 10000, date: '2026-10-20'),
            ],
            expenses: [
              entry('x', 90000, date: '2026-09-28'),
              entry('y', 15000, date: '2026-10-07'),
            ],
            budgets: [_at('b', 1000, type, 1)],
          ).savings;
          expect(s.money, const Money(25000), reason: '$type $day');
          expect(s.joining.isNegative, isFalse);
          expect(s.lastMonth, const Money(-40000));
        }
      }
    });

    test('last month is the calendar month before, also in January', () {
      final h = homeSummary(
        data(
          anchor: '2027-01-05',
          income: [entry('i', 100, date: '2026-12-31')],
        ),
        Scope.mine,
      );
      expect(h.savings.lastMonth, const Money(100));
    });
  });

  test('the words on Home', () {
    Period p(PeriodType t) => Period.containing(t, d('2026-12-25'));
    expect(AppStrings.periodEnds(p(PeriodType.daily)), 'Ends today');
    expect(AppStrings.periodEnds(p(PeriodType.weekly)), 'Ends 27 Dec');
    expect(AppStrings.periodEnds(p(PeriodType.monthly)), 'Ends 31 Dec');

    expect(AppStrings.ofBudget('₱290', PeriodType.daily), 'of ₱290 today');
    expect(AppStrings.ofBudget('₱290', PeriodType.weekly), 'of ₱290 a week');
    expect(AppStrings.ofBudget('₱290', PeriodType.monthly), 'of ₱290 a month');

    String joins(PeriodType t) =>
        AppStrings.joinsSavings(const Money(719500), p(t), kPhp);
    expect(joins(PeriodType.daily), '+₱7,195 joins tomorrow');
    expect(joins(PeriodType.weekly), '+₱7,195 joins on 28 Dec');
    expect(joins(PeriodType.monthly), '+₱7,195 joins on 1 Jan');

    String saved(int minor) => AppStrings.savedLastMonth(Money(minor), kPhp);
    expect(saved(320000), 'Saved ₱3,200 last month');
    expect(saved(-50000), 'Overspent ₱500 last month');
    expect(saved(0), 'Saved ₱0 last month');
  });
}
