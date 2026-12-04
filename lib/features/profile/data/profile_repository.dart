import 'package:supabase_flutter/supabase_flutter.dart';

/// The parts of `public.profiles` the session needs. The profile row itself
/// is created by the `handle_new_user` trigger at sign up.
abstract interface class ProfileRepository {
  Future<bool> isOnboardingComplete(String userId);

  Future<void> completeOnboarding(String userId);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._db);

  final SupabaseClient _db;

  @override
  Future<bool> isOnboardingComplete(String userId) async {
    final row = await _db
        .from('profiles')
        .select('onboarding_complete')
        .eq('id', userId)
        .maybeSingle();
    return row?['onboarding_complete'] == true;
  }

  @override
  Future<void> completeOnboarding(String userId) async {
    await _db
        .from('profiles')
        .update({'onboarding_complete': true})
        .eq('id', userId);
  }
}
