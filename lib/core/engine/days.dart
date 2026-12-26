/// Spending day by day: the calendar strip and the list under it.
library;

import 'calendar.dart';
import 'home.dart';
import 'models.dart';
import 'money.dart';

/// What went out and came in on one day.
class DayTotal {
  const DayTotal({this.spent = Money.zero, this.received = Money.zero});

  final Money spent;
  final Money received;
}

/// Totals for every day that has an entry in [scope].
Map<CalendarDate, DayTotal> dayTotals(EngineData data, Scope scope) {
  final days = <CalendarDate, DayTotal>{};
  for (final row in recentTransactions(data, scope)) {
    final day = days[row.entry.date] ?? const DayTotal();
    days[row.entry.date] = DayTotal(
      spent: row.isExpense ? day.spent + row.entry.amount : day.spent,
      received: row.isExpense ? day.received : day.received + row.entry.amount,
    );
  }
  return days;
}

/// Every expense and income inside [period], newest first.
List<TransactionRow> transactionsIn(
  EngineData data,
  Scope scope,
  Period period,
) => [
  for (final row in recentTransactions(data, scope))
    if (period.contains(row.entry.date)) row,
];

/// "₱230", "₱12.5k", "₱1.2M": short enough to sit under a day. Rounded
/// down, so it never shows more than was spent.
String compactMoney(Money amount, Currency currency) {
  final whole = Money(amount.minor).format(currency, showFraction: false);
  var units = amount.minor;
  for (var i = 0; i < currency.exponent; i++) {
    units ~/= 10;
  }
  if (units < 10000) return whole;
  final (size, letter) = units < 1000000 ? (1000, 'k') : (1000000, 'M');
  final tenths = units ~/ (size ~/ 10);
  final rest = tenths % 10 == 0 ? '' : '.${tenths % 10}';
  return '${currency.symbol}${tenths ~/ 10}$rest$letter';
}
