import 'dart:typed_data';

import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/profile/data/image_picker_photo_picker.dart';
import 'package:athena/features/profile/data/photo_picker.dart';
import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => ImagePickerPhotoPicker(),
);

/// Where someone's profile picture is stored; null when they have none.
/// Yours follows your profile; your partner's is read fresh each time a
/// screen shows it.
final avatarPathProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  userId,
) async {
  if (userId == ref.watch(currentUserIdProvider)) {
    return (await ref.watch(myProfileProvider.future))?.avatarPath;
  }
  final p = await ref.read(profileRepositoryProvider).fetchProfile(userId);
  return p?.avatarPath;
});

/// The picture at a storage path. A path never changes its picture, so
/// this is kept for the whole session.
final _avatarBytesProvider = FutureProvider.family<Uint8List?, String>((
  ref,
  path,
) async {
  try {
    return await ref.read(profileRepositoryProvider).avatarBytes(path);
  } on Object catch (_) {
    return null; // Show the fallback rather than an error.
  }
});

/// Someone's profile picture, or null to show the default.
final avatarProvider = FutureProvider.autoDispose.family<Uint8List?, String>((
  ref,
  userId,
) async {
  final path = await ref.watch(avatarPathProvider(userId).future);
  if (path == null) return null;
  return ref.watch(_avatarBytesProvider(path).future);
});

/// What the Profile screen can change.
final profileActionsProvider = Provider<ProfileActions>(ProfileActions.new);

class ProfileActions {
  ProfileActions(this._ref);

  final Ref _ref;

  ProfileRepository get _repo => _ref.read(profileRepositoryProvider);

  String get _me {
    final id = _ref.read(currentUserIdProvider);
    if (id == null) throw StateError('Not signed in.');
    return id;
  }

  Future<void> rename(String displayName) async {
    await _repo.updateDisplayName(_me, displayName.trim());
    _ref.invalidate(myProfileProvider);
    // Your partner's list of members shows this name too.
    await _ref.read(householdProvider.notifier).refresh();
  }

  Future<void> setNotifications({required bool on}) async {
    await _repo.setNotifications(_me, on: on);
    _ref.invalidate(myProfileProvider);
  }

  /// Opens the photo picker and uploads the choice. False when the user
  /// backed out.
  Future<bool> changePhoto() async {
    final photo = await _ref.read(photoPickerProvider).pick();
    if (photo == null) return false;
    await _repo.uploadAvatar(_me, photo.bytes, contentType: photo.contentType);
    _ref.invalidate(myProfileProvider);
    return true;
  }
}
