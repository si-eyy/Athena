import 'package:athena/features/transactions/data/money_change.dart';

/// The money tables on the server. Every method throws a `MoneyFailure` on
/// error.
abstract interface class MoneyServer {
  /// Every row the user may see.
  Future<MoneyRows> load();

  /// Does [step]. [again] when it has waited on the phone: it may have been
  /// done already, which is fine, and others may have changed things since.
  ///
  /// False when it no longer applies ([MoneyStep.unlessSet]).
  Future<bool> run(MoneyStep step, {required bool again});

  /// The household the user is in now.
  Future<String?> householdId();

  /// Fires when a row this user can see changes, for example when a partner
  /// adds a shared expense.
  Stream<void> changes(String householdId);
}
