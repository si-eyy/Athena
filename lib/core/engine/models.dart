/// Plain input models for the engine. No Flutter, Riverpod or Supabase.
library;

import 'calendar.dart';
import 'constants.dart';
import 'money.dart';

enum RowVisibility { private, shared }

/// `mine` is every row I own. `ours` is shared rows from all members.
enum Scope { mine, ours }

enum BudgetStatus { noBudget, onTrack, gettingClose, overspending }

class Member {
  const Member({required this.id, required this.name});
  final String id;
  final String name;
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.sortOrder,
  });
  final String id;
  final String name;
  final int sortOrder;
}

/// One expense or one income row.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.ownerId,
    required this.categoryId,
    required this.amount,
    required this.date,
    required this.visibility,
    this.createdAt,
    this.billId,
  });
  final String id;
  final String ownerId;
  final String categoryId;
  final Money amount;
  final CalendarDate date;
  final RowVisibility visibility;
  final DateTime? createdAt;

  /// The To Pay bill this expense paid, if any.
  final String? billId;
}

/// A budget. A null [categoryId] means an overall budget.
class Budget {
  const Budget({
    required this.id,
    required this.ownerId,
    required this.amount,
    required this.period,
    required this.visibility,
    this.categoryId,
    this.createdAt,
  });
  final String id;
  final String ownerId;
  final String? categoryId;
  final Money amount;
  final PeriodType period;
  final RowVisibility visibility;
  final DateTime? createdAt;
}

class ToPayItem {
  const ToPayItem({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.visibility,
    this.paidAt,
  });
  final String id;
  final String ownerId;
  final String name;
  final Money amount;
  final CalendarDate dueDate;
  final RowVisibility visibility;
  final DateTime? paidAt;

  bool get isPaid => paidAt != null;

  ToPayItem copyWith({
    String? name,
    Money? amount,
    CalendarDate? dueDate,
    RowVisibility? visibility,
  }) => ToPayItem(
    id: id,
    ownerId: ownerId,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    dueDate: dueDate ?? this.dueDate,
    visibility: visibility ?? this.visibility,
    paidAt: paidAt,
  );
}

class Goal {
  const Goal({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.target,
    required this.visibility,
  });
  final String id;
  final String ownerId;
  final String name;
  final Money target;
  final RowVisibility visibility;
}

/// Money moved into a goal. A withdrawal is a negative amount.
class GoalContribution {
  const GoalContribution({
    required this.id,
    required this.goalId,
    required this.userId,
    required this.amount,
    required this.date,
  });
  final String id;
  final String goalId;
  final String userId;
  final Money amount;
  final CalendarDate date;
}

/// Whether a row is visible in [scope] for user [me].
bool inScope({
  required String ownerId,
  required RowVisibility visibility,
  required Scope scope,
  required String me,
}) {
  return scope == Scope.mine
      ? ownerId == me
      : visibility == RowVisibility.shared;
}

/// Everything the engine reads. The engine only ever receives rows that
/// row-level security already allows the current user to see.
class EngineData {
  const EngineData({
    required this.currentUserId,
    required this.anchor,
    this.expenses = const [],
    this.income = const [],
    this.budgets = const [],
    this.toPayItems = const [],
    this.goals = const [],
    this.contributions = const [],
    this.members = const [],
    this.categories = const [],
    this.weekStartsOn = DateTime.monday,
    this.warnBps = kDefaultWarnBps,
  });

  final String currentUserId;
  final CalendarDate anchor;
  final List<LedgerEntry> expenses;
  final List<LedgerEntry> income;
  final List<Budget> budgets;
  final List<ToPayItem> toPayItems;
  final List<Goal> goals;
  final List<GoalContribution> contributions;
  final List<Member> members;
  final List<Category> categories;
  final int weekStartsOn;
  final int warnBps;

  Member get me {
    for (final m in members) {
      if (m.id == currentUserId) return m;
    }
    return Member(id: currentUserId, name: '');
  }

  /// Members counted in [scope]: just me for `mine`, everyone for `ours`.
  List<Member> membersFor(Scope scope) {
    if (scope == Scope.mine || members.isEmpty) return [me];
    return members;
  }

  Map<String, int> get categoryOrder => {
    for (final c in categories) c.id: c.sortOrder,
  };
}
