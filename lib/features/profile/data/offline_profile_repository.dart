import 'dart:typed_data';

import 'package:athena/core/phone_copy.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/profile/data/profile_repository.dart';

/// [ProfileRepository] that keeps your name, currency and settings on the
/// phone, so the app opens without internet. Changing them still needs it.
class OfflineProfileRepository implements ProfileRepository {
  OfflineProfileRepository(this._server, this._notes);

  final ProfileRepository _server;
  final PhoneNotes _notes;

  static String profileNote(String userId) => 'profile.$userId';
  static String onboardedNote(String userId) => 'onboarded.$userId';

  late final _copy = PhoneCopy<ProfileInfo>(
    notes: _notes,
    toJson: (p) => {
      'name': p.displayName,
      'currency': p.currencyCode,
      'avatar': p.avatarPath,
      'notifications': p.notificationsOn,
      'dark': p.darkMode,
    },
    fromJson: (j) => ProfileInfo(
      displayName: j['name'] as String,
      currencyCode: j['currency'] as String,
      avatarPath: j['avatar'] as String?,
      notificationsOn: j['notifications'] as bool,
      darkMode: j['dark'] as bool,
    ),
  );

  /// Once done it stays done, so the phone need not ask again.
  @override
  Future<bool> isOnboardingComplete(String userId) async {
    try {
      if (await _notes.read(onboardedNote(userId)) != null) return true;
    } on Object {
      // Ask the server.
    }
    final done = await _server.isOnboardingComplete(userId);
    if (done) await _onboarded(userId);
    return done;
  }

  Future<void> _onboarded(String userId) async {
    try {
      await _notes.write(onboardedNote(userId), 'yes');
    } on Object {
      // The server knows.
    }
  }

  @override
  Future<ProfileInfo?> fetchProfile(String userId) =>
      _copy.latest(profileNote(userId), () => _server.fetchProfile(userId));

  Future<void> _saved(
    String userId, {
    String? name,
    String? currency,
    String? avatar,
    bool? notifications,
    bool? dark,
  }) => _copy.change(
    profileNote(userId),
    (p) => ProfileInfo(
      displayName: name ?? p.displayName,
      currencyCode: currency ?? p.currencyCode,
      avatarPath: avatar ?? p.avatarPath,
      notificationsOn: notifications ?? p.notificationsOn,
      darkMode: dark ?? p.darkMode,
    ),
  );

  @override
  Future<void> completeOnboarding(
    String userId, {
    String? displayName,
    String? currencyCode,
  }) async {
    await _server.completeOnboarding(
      userId,
      displayName: displayName,
      currencyCode: currencyCode,
    );
    await _onboarded(userId);
    await _saved(userId, name: displayName, currency: currencyCode);
  }

  @override
  Future<void> updateDisplayName(String userId, String displayName) async {
    await _server.updateDisplayName(userId, displayName);
    await _saved(userId, name: displayName);
  }

  @override
  Future<void> setNotifications(String userId, {required bool on}) async {
    await _server.setNotifications(userId, on: on);
    await _saved(userId, notifications: on);
  }

  @override
  Future<void> setDarkMode(String userId, {required bool on}) async {
    await _server.setDarkMode(userId, on: on);
    await _saved(userId, dark: on);
  }

  @override
  Future<String> uploadAvatar(
    String userId,
    Uint8List bytes, {
    required String contentType,
  }) async {
    final path = await _server.uploadAvatar(
      userId,
      bytes,
      contentType: contentType,
    );
    await _saved(userId, avatar: path);
    return path;
  }

  @override
  Future<Uint8List> avatarBytes(String path) => _server.avatarBytes(path);
}
