/// Add sheet validation rules (Section 6.7).
library;

import 'calendar.dart';
import 'money.dart';

/// Expense or income: amount above 0 and a category chosen.
bool canSubmitEntry({required Money amount, required String? categoryId}) =>
    amount.isPositive && categoryId != null && categoryId.isNotEmpty;

/// To pay: amount above 0, a name, and a due date.
bool canSubmitToPay({
  required Money amount,
  required String name,
  required CalendarDate? dueDate,
}) => amount.isPositive && name.trim().isNotEmpty && dueDate != null;

/// Goal: a name and a target above 0.
bool canSubmitGoal({required String name, required Money target}) =>
    name.trim().isNotEmpty && target.isPositive;

/// True when an expense would push total balance below zero. Allowed, but
/// the UI shows a warning.
bool wouldGoNegative({required Money totalBalance, required Money expense}) =>
    (totalBalance - expense).isNegative;
