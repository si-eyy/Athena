import 'package:athena/core/engine/engine.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);

const List<Category> kCats = [
  Category(id: 'food', name: 'Food & Dining', sortOrder: 0),
  Category(id: 'bills', name: 'Bills & Utilities', sortOrder: 1),
  Category(id: 'transport', name: 'Transportation', sortOrder: 2),
  Category(id: 'education', name: 'Education', sortOrder: 3),
  Category(id: 'leisure', name: 'Leisure', sortOrder: 4),
  Category(id: 'shopping', name: 'Shopping', sortOrder: 5),
  Category(id: 'health', name: 'Health', sortOrder: 6),
];

LedgerEntry entry(
  String id,
  int minor, {
  String owner = 'me',
  String cat = 'food',
  String date = '2026-10-18',
  RowVisibility vis = RowVisibility.private,
  DateTime? createdAt,
}) {
  return LedgerEntry(
    id: id,
    ownerId: owner,
    categoryId: cat,
    amount: Money(minor),
    date: d(date),
    visibility: vis,
    createdAt: createdAt,
  );
}

Budget budget(
  String id,
  int minor,
  PeriodType period, {
  String owner = 'me',
  String? cat,
  RowVisibility vis = RowVisibility.private,
}) {
  return Budget(
    id: id,
    ownerId: owner,
    categoryId: cat,
    amount: Money(minor),
    period: period,
    visibility: vis,
  );
}

EngineData data({
  String anchor = '2026-10-18',
  List<LedgerEntry> expenses = const [],
  List<LedgerEntry> income = const [],
  List<Budget> budgets = const [],
  List<ToPayItem> toPay = const [],
  List<Goal> goals = const [],
  List<GoalContribution> contributions = const [],
  List<Member> members = const [Member(id: 'me', name: 'Charles')],
  int warnBps = kDefaultWarnBps,
}) {
  return EngineData(
    currentUserId: 'me',
    anchor: d(anchor),
    expenses: expenses,
    income: income,
    budgets: budgets,
    toPayItems: toPay,
    goals: goals,
    contributions: contributions,
    members: members,
    categories: kCats,
    warnBps: warnBps,
  );
}
