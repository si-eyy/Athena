import 'package:athena/core/engine/engine.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

LedgerEntry _e(
  String id,
  int minor,
  CalendarDate date, {
  String owner = 'u1',
  bool shared = false,
  DateTime? at,
}) => LedgerEntry(
  id: id,
  ownerId: owner,
  categoryId: 'food',
  amount: Money(minor),
  date: date,
  visibility: shared ? RowVisibility.shared : RowVisibility.private,
  createdAt: at,
);

void main() {
  const d24 = CalendarDate(2026, 12, 24);
  const d25 = CalendarDate(2026, 12, 25);
  final data = EngineData(
    currentUserId: 'u1',
    anchor: d25,
    expenses: [
      _e('a', 10000, d25, at: DateTime(2026, 12, 25, 9)),
      _e('b', 2500, d25, at: DateTime(2026, 12, 25, 19, 8)),
      _e('c', 700, d24, shared: true),
      _e('d', 900, d24, owner: 'u2', shared: true),
    ],
    income: [_e('i', 50000, d24)],
  );

  test('adds up each day, by scope', () {
    final mine = dayTotals(data, Scope.mine);
    expect(mine[d25]!.spent, const Money(12500));
    expect(mine[d25]!.received, Money.zero);
    expect(mine[d24]!.spent, const Money(700));
    expect(mine[d24]!.received, const Money(50000));
    expect(mine.length, 2);

    final ours = dayTotals(data, Scope.ours);
    expect(ours[d24]!.spent, const Money(1600)); // both people
    expect(ours[d25], isNull); // private
  });

  test('lists one day, week or month, newest first', () {
    List<String> ids(PeriodType type, CalendarDate on) => [
      for (final r in transactionsIn(
        data,
        Scope.mine,
        Period.containing(type, on),
      ))
        r.entry.id,
    ];
    expect(ids(PeriodType.daily, d25), ['b', 'a']);
    expect(ids(PeriodType.daily, const CalendarDate(2026, 12, 23)), isEmpty);
    expect(ids(PeriodType.weekly, d25), ['b', 'a', 'i', 'c']);
    expect(ids(PeriodType.monthly, const CalendarDate(2026, 11, 3)), isEmpty);
  });

  test('statistics can look at another day', () {
    final day = periodStats(data, PeriodType.daily, Scope.mine, on: d24);
    expect(day.period.start, d24);
    expect(day.totalSpent, const Money(700));
    expect(
      periodStats(data, PeriodType.daily, Scope.mine).totalSpent,
      const Money(12500),
    );
  });

  test('short amounts fit under a day and never round up', () {
    String short(int pesos, [int cents = 0]) =>
        compactMoney(Money(pesos * 100 + cents), kPhp);
    expect(short(230), '₱230');
    expect(short(9999), '₱9,999');
    expect(short(10000), '₱10k');
    expect(short(12590), '₱12.5k');
    expect(short(999999, 99), '₱999.9k');
    expect(short(1250000), '₱1.2M');
    expect(compactMoney(const Money(12590), currencyFor('JPY')), '¥12.5k');
  });

  test('the notes under Income, Expenses and Balance', () {
    final month = homeSummary(data, Scope.mine);
    expect(month.lastExpense!.id, 'b');
    expect(AppStrings.endsOn(month.month.endInclusive), 'Ends 31 Dec');
    expect(
      AppStrings.lastExpense(month.lastExpense, d25),
      'Last today, 7:08pm',
    );
    expect(
      AppStrings.lastExpense(
        _e('x', 1, d24, at: DateTime(2026, 12, 24, 12)),
        d25,
      ),
      'Last 24 Dec, 12pm',
    );
    // Recorded on a later day: that hour says nothing about the expense.
    expect(
      AppStrings.lastExpense(
        _e('x', 1, d24, at: DateTime(2026, 12, 25, 12)),
        d25,
      ),
      'Last 24 Dec',
    );
    expect(AppStrings.lastExpense(null, d25), 'None yet');
    expect(
      AppStrings.balanceNote(const Money(100), const Money(62), 6256),
      '62% left',
    );
    expect(
      AppStrings.balanceNote(const Money(100), const Money(-1), 0),
      'Over your income',
    );
    expect(AppStrings.balanceNote(Money.zero, Money.zero, 0), 'This month');
  });

  test('last month\'s expense is not the last one this month', () {
    final old = EngineData(
      currentUserId: 'u1',
      anchor: d25,
      expenses: [_e('n', 500, const CalendarDate(2026, 11, 30))],
    );
    expect(homeSummary(old, Scope.mine).lastExpense, isNull);
  });

  test('names the day, week and month', () {
    String name(PeriodType t, CalendarDate on) =>
        AppStrings.periodName(Period.containing(t, on));
    expect(name(PeriodType.daily, d25), 'Friday, 25 December');
    expect(name(PeriodType.weekly, d25), '21 – 27 December');
    expect(
      name(PeriodType.weekly, const CalendarDate(2026, 12, 30)),
      '28 Dec – 3 Jan',
    );
    expect(name(PeriodType.monthly, d25), 'December 2026');
  });
}
