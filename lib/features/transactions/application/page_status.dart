import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PageStatus {
  /// The first load is on its way: show placeholders, never zeros.
  loading,

  /// There is nothing to show and the load failed: say so, offer a retry.
  failed,
  ready,
}

/// Whether Home, Wallet and Statistics have real figures to show yet.
final pageStatusProvider = Provider<PageStatus>((ref) {
  final money = ref.watch(moneyProvider);
  final profile = ref.watch(myProfileProvider);
  final household = ref.watch(householdProvider);

  bool first(AsyncValue<Object?> v) =>
      v.isLoading && !v.hasError && v.value == null;

  // Reloading means the account changed: the figures still held are the
  // last account's, or the empty set from when nobody was signed in.
  final moneyWaits =
      money.isLoading &&
      !money.hasError &&
      (!money.hasValue || money.isReloading);
  if (moneyWaits || first(profile) || first(household)) {
    return PageStatus.loading;
  }
  if ((money.hasError && !money.hasValue) ||
      // Without your profile the currency would be a guess.
      (profile.hasError && !profile.hasValue)) {
    return PageStatus.failed;
  }
  return PageStatus.ready;
});

/// "Try again": reloads what is missing. Returns once there is an answer
/// either way.
Future<void> retryPage(WidgetRef ref) async {
  ref
    ..invalidate(myProfileProvider)
    ..invalidate(householdProvider)
    ..invalidate(moneyProvider);
  try {
    await Future.wait([
      ref.read(myProfileProvider.future),
      ref.read(moneyProvider.future),
    ]).timeout(const Duration(seconds: 8));
  } on Object {
    // Still offline: the card stays, ready for another try.
  }
}
