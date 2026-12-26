import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// With less than this left Athena worries: 200 in the user's currency.
const Money kLowBalance = Money(20000);

/// How Athena feels about the money that is left, then about the budget.
enum MoneyMood {
  fine(AthenaAction.idle),
  worried(AthenaAction.worried),
  sad(AthenaAction.sad);

  const MoneyMood(this.rest);

  /// What she does while nothing else happens.
  final AthenaAction rest;

  /// Sad with nothing left and worried below [kLowBalance]. With enough
  /// money the budget decides: worried when it is nearly used, sad when it is
  /// over. A new account has nothing to be sad about yet.
  static MoneyMood of(HomeSummary summary) {
    final left = summary.savings.money;
    if (summary.recent.isEmpty && left.isZero) return fine;
    if (!left.isPositive) return sad;
    if (left < kLowBalance) return worried;
    return switch (summary.budgetStatus) {
      BudgetStatus.overspending => sad,
      BudgetStatus.gettingClose => worried,
      BudgetStatus.onTrack || BudgetStatus.noBudget => fine,
    };
  }

  /// What she says about it on Home, or null when all is well.
  String? message(HomeSummary summary, Currency currency) {
    if (this == fine) return null;
    final left = summary.savings.money;
    if (left < kLowBalance) {
      return left.isPositive
          ? AppStrings.moodWorried(left.format(currency))
          : left.isNegative
          ? AppStrings.moodShort((-left).format(currency))
          : AppStrings.moodEmpty;
    }
    final budget = summary.budgetLeft;
    final type = summary.period.type;
    return budget.isPositive
        ? AppStrings.moodBudgetClose(budget.format(currency), type)
        : budget.isNegative
        ? AppStrings.moodBudgetOver((-budget).format(currency), type)
        : AppStrings.moodBudgetUsed(type);
  }
}

/// Her mood for the balance Home shows, yours or the shared one.
final moneyMoodProvider = Provider<MoneyMood>(
  (ref) => MoneyMood.of(
    homeSummary(
      ref.watch(engineDataProvider),
      ref.watch(effectiveScopeProvider),
    ),
  ),
);
