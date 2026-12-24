import 'dart:typed_data';

import 'package:athena/core/supabase/fresh_session.dart';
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

  Future<void> updateDisplayName(String userId, String displayName);

  Future<void> setNotifications(String userId, {required bool on});

  Future<void> setDarkMode(String userId, {required bool on});

  /// Stores a new profile picture in the `avatars` bucket, points the
  /// profile at it, then deletes the old one. Returns the new path.
  Future<String> uploadAvatar(
    String userId,
    Uint8List bytes, {
    required String contentType,
  });

  /// The picture at [path]: yours or your partner's (storage rules allow
  /// nobody else).
  Future<Uint8List> avatarBytes(String path);
}

/// What the app needs from `public.profiles`.
class ProfileInfo {
  const ProfileInfo({
    this.displayName = '',
    this.currencyCode = 'PHP',
    this.avatarPath,
    this.notificationsOn = true,
    this.darkMode = false,
  });

  final String displayName;
  final String currencyCode;

  /// Path in the `avatars` bucket, e.g. `<uid>/1765432100000.jpg`.
  final String? avatarPath;
  final bool notificationsOn;
  final bool darkMode;
}

/// File endings for the picture types the bucket accepts.
const Map<String, String> kAvatarTypes = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
};

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._db);

  final SupabaseClient _db;

  @override
  Future<bool> isOnboardingComplete(String userId) async {
    final row = await withFreshSession(
      _db,
      () => _db
          .from('profiles')
          .select('onboarding_complete')
          .eq('id', userId)
          .maybeSingle(),
    );
    return row?['onboarding_complete'] == true;
  }

  @override
  Future<ProfileInfo?> fetchProfile(String userId) async {
    final row = await withFreshSession(
      _db,
      () => _db
          .from('profiles')
          .select(
            'display_name, currency_code, avatar_path, notifications_enabled, '
            'dark_mode',
          )
          .eq('id', userId)
          .maybeSingle(),
    );
    if (row == null) return null;
    return ProfileInfo(
      displayName: (row['display_name'] as String?) ?? '',
      currencyCode: (row['currency_code'] as String?) ?? 'PHP',
      avatarPath: row['avatar_path'] as String?,
      notificationsOn: (row['notifications_enabled'] as bool?) ?? true,
      darkMode: (row['dark_mode'] as bool?) ?? false,
    );
  }

  @override
  Future<void> updateDisplayName(String userId, String displayName) =>
      withFreshSession(
        _db,
        () => _db
            .from('profiles')
            .update({'display_name': displayName})
            .eq('id', userId),
      );

  @override
  Future<void> setNotifications(String userId, {required bool on}) =>
      withFreshSession(
        _db,
        () => _db
            .from('profiles')
            .update({'notifications_enabled': on})
            .eq('id', userId),
      );

  @override
  Future<void> setDarkMode(String userId, {required bool on}) =>
      withFreshSession(
        _db,
        () => _db.from('profiles').update({'dark_mode': on}).eq('id', userId),
      );

  @override
  Future<String> uploadAvatar(
    String userId,
    Uint8List bytes, {
    required String contentType,
  }) async {
    final ext = kAvatarTypes[contentType];
    if (ext == null) throw ArgumentError.value(contentType, 'contentType');
    final old = await withFreshSession(
      _db,
      () => _db
          .from('profiles')
          .select('avatar_path')
          .eq('id', userId)
          .maybeSingle(),
    );
    // A new name every time, so no phone shows a stale cached picture.
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final bucket = _db.storage.from('avatars');
    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );
    await withFreshSession(
      _db,
      () => _db.from('profiles').update({'avatar_path': path}).eq('id', userId),
    );
    final previous = old?['avatar_path'] as String?;
    if (previous != null && previous != path) {
      // Best effort: a leftover file only costs storage.
      try {
        await bucket.remove([previous]);
      } on Object catch (_) {}
    }
    return path;
  }

  @override
  Future<Uint8List> avatarBytes(String path) =>
      _db.storage.from('avatars').download(path);

  @override
  Future<void> completeOnboarding(
    String userId, {
    String? displayName,
    String? currencyCode,
  }) async {
    await withFreshSession(
      _db,
      () => _db
          .from('profiles')
          .update({
            'onboarding_complete': true,
            'display_name': ?displayName,
            'currency_code': ?currencyCode,
          })
          .eq('id', userId),
    );
  }
}
