import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The signed-in user's name and currency from onboarding. Reloads when
/// the user changes (sign in, sign out, onboarding finished).
final myProfileProvider = FutureProvider<ProfileInfo?>((ref) async {
  final id = ref.watch(currentUserIdProvider);
  if (id == null) return null;
  return ref.read(profileRepositoryProvider).fetchProfile(id);
});

/// The user's currency, Philippine peso until the profile loads.
final myCurrencyProvider = Provider<Currency>(
  (ref) =>
      currencyFor(ref.watch(myProfileProvider).value?.currencyCode ?? 'PHP'),
);
