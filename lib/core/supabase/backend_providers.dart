import 'package:athena/features/assistant/data/supabase_athena_store.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/auth/data/supabase_auth_repository.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/data/offline_household_repository.dart';
import 'package:athena/features/household/data/supabase_household_repository.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/profile/data/offline_profile_repository.dart';
import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:athena/features/transactions/application/today.dart';
import 'package:athena/features/transactions/data/offline_money_repository.dart';
import 'package:athena/features/transactions/data/supabase_money_server.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Backend access. main.dart initialises Supabase before the first read;
/// tests override these with in-memory fakes.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(Supabase.instance.client.auth),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => OfflineProfileRepository(
    SupabaseProfileRepository(Supabase.instance.client),
    ref.watch(phoneNotesProvider),
  ),
);

final householdRepositoryProvider = Provider<HouseholdRepository>(
  (ref) => OfflineHouseholdRepository(
    SupabaseHouseholdRepository(Supabase.instance.client),
    ref.watch(phoneNotesProvider),
    userId: () => ref.read(authRepositoryProvider).currentUser?.id,
  ),
);

/// A new one for each account, so nothing one person did without internet
/// can end up in the next person's account.
final moneyRepositoryProvider = Provider<MoneyRepository>((ref) {
  final me = ref.watch(currentUserIdProvider) ?? '';
  final money = OfflineMoneyRepository(
    userId: me,
    server: SupabaseMoneyServer(Supabase.instance.client, me),
    notes: ref.watch(phoneNotesProvider),
    clock: ref.watch(clockProvider),
  );
  ref.onDispose(money.close);
  return money;
});

/// Removes the figures, profile and household of [userId] from this phone.
/// Changes that still wait to be sent stay, for when they sign in again.
Future<void> forgetOnPhone(PhoneNotes notes, String userId) async {
  for (final name in [
    OfflineMoneyRepository.rowsNote(userId),
    OfflineProfileRepository.profileNote(userId),
    OfflineProfileRepository.onboardedNote(userId),
    OfflineHouseholdRepository.note(userId),
  ]) {
    await notes.remove(name);
  }
}

final athenaStoreProvider = Provider<AthenaStore>(
  (ref) => SupabaseAthenaStore(Supabase.instance.client),
);

final phoneNotesProvider = Provider<PhoneNotes>((ref) => SettingsPhoneNotes());
