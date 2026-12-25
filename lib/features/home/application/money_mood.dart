import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Below this total balance Athena worries: 200 in the user's currency.
const Money kLowBalance = Money(20000);

/// How Athena feels about the total balance.
enum MoneyMood {
  fine(AthenaAction.idle),
  worried(AthenaAction.worried),
  sad(AthenaAction.sad);

  const MoneyMood(this.rest);

  /// What she does while nothing else happens.
  final AthenaAction rest;

  /// Sad with nothing left, worried below [kLowBalance]. A new account has
  /// nothing to be sad about yet.
  static MoneyMood of(HomeSummary summary) {
    final total = summary.totalBalance;
    if (total >= kLowBalance || (summary.recent.isEmpty && total.isZero)) {
      return fine;
    }
    return total.isPositive ? worried : sad;
  }

  /// What she says about it on Home, or null when all is well.
  String? message(Money total, Currency currency) => switch (this) {
    fine => null,
    worried => AppStrings.moodWorried(total.format(currency)),
    sad when total.isNegative => AppStrings.moodShort(
      (-total).format(currency),
    ),
    sad => AppStrings.moodEmpty,
  };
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
