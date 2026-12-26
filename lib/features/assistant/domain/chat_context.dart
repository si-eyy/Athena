import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/l10n/app_strings.dart';

/// How many categories and goals Athena is told about.
const int kChatContextCategories = 6;
const int kChatContextGoals = 5;

/// Room for what she knows, in characters: the newest facts that fit.
const int kChatContextMemory = 1200;

String _pct(int bps) => '${(bps / 100).round()}%';

/// This month's totals in a few plain lines, given with each question so
/// Athena can answer from the user's own numbers, then what she has been
/// told ([memories]). Totals only, no single transaction or note. She runs
/// on the phone, so none of this is sent anywhere.
///
/// [together] is what each person spent from the shared budget.
String chatBudgetContext({
  required HomeSummary summary,
  required Currency currency,
  required Map<String, String> categoryNames,
  required CalendarDate today,
  String name = '',
  bool hasPartner = false,
  String partnerName = '',
  List<({String name, Money spent})> together = const [],
  List<AthenaMemory> memories = const [],
  bool lowBalance = false,
}) {
  String m(Money v) => v.format(currency, showFraction: false);
  final month = summary.month.start;
  final lines = <String>[
    if (name.trim().isNotEmpty) 'Name: ${name.trim()}',
    hasPartner
        ? 'Household: budgets together with a partner'
              '${partnerName.trim().isEmpty ? '' : ', ${partnerName.trim()}'}'
        : 'Household: budgets alone',
    'Currency: ${currency.code} (${currency.symbol})',
    'Today: $today',
    'This month (${AppStrings.monthNames[month.month - 1]} ${month.year}): '
        'income ${m(summary.income)}, spent ${m(summary.expenses)}, '
        'left ${m(summary.balance)}',
  ];

  // Only when it is the money her worried or sad face is about.
  if (lowBalance) {
    lines.add('Money left now: ${m(summary.savings.money)}, very low');
  }

  final savings = summary.savings;
  final period = summary.period;
  if (!savings.money.isZero) {
    lines.add('Total balance (savings): ${m(savings.total)}');
    if (savings.joining.isPositive) {
      lines.add(
        'Not spent yet, joins the savings after ${period.endInclusive}: '
        '${m(savings.joining)}',
      );
    }
  }
  if (savings.lastMonth case final saved?) {
    lines.add(
      saved.isNegative
          ? 'Overspent last month: ${m(-saved)}'
          : 'Saved last month: ${m(saved)}',
    );
  }

  final p = summary.progress;
  if (p.source == ProgressSource.budget) {
    lines.add(
      'Monthly budget: ${m(p.spent)} of ${m(p.total)} used (${_pct(p.pctBps)})',
    );
  } else {
    lines.add('Monthly budget: not set');
  }
  // The budget the user counts down on Home, when it is not the month's.
  if (summary.budget.isPositive && period.type != PeriodType.monthly) {
    final left = summary.budgetLeft;
    lines.add(
      '${period.type == PeriodType.daily ? "Today's" : "This week's"} budget: '
      '${m(summary.periodExpenses)} of ${m(summary.budget)} used, '
      '${left.isNegative ? '${m(-left)} over' : '${m(left)} left'}',
    );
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

  if (together.any((p) => !p.spent.isZero)) {
    final each = together.map((p) => '${p.name} ${m(p.spent)}').join(', ');
    lines.add('Shared spending this month: $each');
  }

  var room = kChatContextMemory;
  final told = <AthenaMemory>[];
  for (final fact in memories.reversed) {
    room -= fact.text.length + 3;
    if (room < 0) break;
    told.insert(0, fact);
  }
  for (final (about, title) in [
    (MemoryAbout.me, 'The user told you about themself:'),
    (MemoryAbout.partner, 'The user told you about their partner:'),
  ]) {
    final facts = told.where((f) => f.about == about);
    if (facts.isEmpty) continue;
    lines
      ..add(title)
      ..addAll(facts.map((f) => '- ${f.text}'));
  }

  return lines.join('\n');
}
