import 'package:athena/core/engine/engine.dart';
import 'package:athena/l10n/app_strings.dart';

/// How many categories and goals Athena is told about.
const int kChatContextCategories = 6;
const int kChatContextGoals = 5;

String _pct(int bps) => '${(bps / 100).round()}%';

/// This month's totals in a few plain lines, sent with each question so
/// Athena can answer from the user's own numbers. Totals only: no single
/// transaction, note or partner name leaves the app.
String chatBudgetContext({
  required HomeSummary summary,
  required Currency currency,
  required Map<String, String> categoryNames,
  required CalendarDate today,
  String name = '',
  bool hasPartner = false,
}) {
  String m(Money v) => v.format(currency, showFraction: false);
  final month = summary.month.start;
  final lines = <String>[
    if (name.trim().isNotEmpty) 'Name: ${name.trim()}',
    hasPartner
        ? 'Household: budgets together with a partner'
        : 'Household: budgets alone',
    'Currency: ${currency.code} (${currency.symbol})',
    'Today: $today',
    'This month (${AppStrings.monthNames[month.month - 1]} ${month.year}): '
        'income ${m(summary.income)}, spent ${m(summary.expenses)}, '
        'left ${m(summary.balance)}',
  ];

  final p = summary.progress;
  if (p.source == ProgressSource.budget) {
    lines.add(
      'Monthly budget: ${m(p.spent)} of ${m(p.total)} used (${_pct(p.pctBps)})',
    );
  } else {
    lines.add('Monthly budget: not set');
  }

  final spent = summary.categories.where((c) => c.amount.isPositive);
  if (spent.isNotEmpty) {
    final top = spent
        .take(kChatContextCategories)
        .map(
          (c) =>
              '${categoryNames[c.categoryId] ?? 'Other'} ${m(c.amount)} '
              '(${_pct(c.shareBps)})',
        )
        .join(', ');
    lines.add('Spending by category this month: $top');
  }

  final due = summary.paymentDue;
  if (due != null) {
    lines.add(
      'Next bill: ${due.item.name} ${m(due.item.amount)} due '
      '${due.item.dueDate}${due.isOverdue ? ' (overdue)' : ''}',
    );
  }
  if (!summary.unpaidToPayTotal.isZero) {
    lines.add('Unpaid bills in total: ${m(summary.unpaidToPayTotal)}');
  }

  if (summary.goals.isNotEmpty) {
    final goals = summary.goals
        .take(kChatContextGoals)
        .map(
          (g) =>
              '${g.goal.name} ${m(g.current)} of ${m(g.goal.target)} '
              '(${_pct(g.progressBps)})${g.completed ? ', reached' : ''}',
        )
        .join('; ');
    lines.add('Savings goals: $goals');
  }

  return lines.join('\n');
}
