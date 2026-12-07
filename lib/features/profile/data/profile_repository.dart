import 'package:supabase_flutter/supabase_flutter.dart';

/// The parts of `public.profiles` the session needs. The profile row itself
/// is created by the `handle_new_user` trigger at sign up.
abstract interface class ProfileRepository {
  Future<bool> isOnboardingComplete(String userId);

  /// The name and currency chosen during onboarding, or null when the
  /// profile row is missing.
  Future<ProfileInfo?> fetchProfile(String userId);

  /// Saves the onboarding answers and marks onboarding done.
  Future<void> completeOnboarding(
    String userId, {
    String? displayName,
    String? currencyCode,
  });
}

/// What Home needs from `public.profiles`.
class ProfileInfo {
  const ProfileInfo({this.displayName = '', this.currencyCode = 'PHP'});

  final String displayName;
  final String currencyCode;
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
  Future<ProfileInfo?> fetchProfile(String userId) async {
    final row = await _db
        .from('profiles')
        .select('display_name, currency_code')
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return ProfileInfo(
      displayName: (row['display_name'] as String?) ?? '',
      currencyCode: (row['currency_code'] as String?) ?? 'PHP',
    );
  }

  @override
  Future<void> completeOnboarding(
    String userId, {
    String? displayName,
    String? currencyCode,
  }) async {
    await _db
        .from('profiles')
        .update({
          'onboarding_complete': true,
          'display_name': ?displayName,
          'currency_code': ?currencyCode,
        })
        .eq('id', userId);
  }
}
