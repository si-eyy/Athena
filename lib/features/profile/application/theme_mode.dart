import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Light or dark, from the Dark Mode switch saved in your profile. Light
/// until the profile loads. Signing out keeps the current look, so the
/// screen does not flash.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    ref.listen(myProfileProvider, (_, next) {
      final profile = next.value;
      if (profile == null || next.isLoading || _saving) return;
      state = _mode(profile.darkMode);
    });
    final profile = ref.read(myProfileProvider).value;
    return _mode(profile?.darkMode ?? false);
  }

  bool _saving = false;

  static ThemeMode _mode(bool dark) => dark ? ThemeMode.dark : ThemeMode.light;

  /// Switches at once, then saves. If saving fails it switches back and
  /// throws, so the screen can say why.
  Future<void> setDark({required bool on}) async {
    final id = ref.read(currentUserIdProvider);
    if (id == null || _saving) return;
    final before = state;
    state = _mode(on);
    _saving = true;
    try {
      await ref.read(profileRepositoryProvider).setDarkMode(id, on: on);
    } on Object {
      if (ref.mounted) state = before;
      rethrow;
    } finally {
      _saving = false;
    }
    if (ref.mounted) ref.invalidate(myProfileProvider);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
