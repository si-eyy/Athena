import 'package:athena/features/assistant/data/supabase_athena_store.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/auth/data/supabase_auth_repository.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/household/data/supabase_household_repository.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:athena/features/transactions/data/supabase_money_repository.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Backend access. main.dart initialises Supabase before the first read;
/// tests override these with in-memory fakes.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(Supabase.instance.client.auth),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(Supabase.instance.client),
);

final householdRepositoryProvider = Provider<HouseholdRepository>(
  (ref) => SupabaseHouseholdRepository(Supabase.instance.client),
);

final moneyRepositoryProvider = Provider<MoneyRepository>(
  (ref) => SupabaseMoneyRepository(Supabase.instance.client),
);

final athenaStoreProvider = Provider<AthenaStore>(
  (ref) => SupabaseAthenaStore(Supabase.instance.client),
);

final phoneNotesProvider = Provider<PhoneNotes>((ref) => SettingsPhoneNotes());
