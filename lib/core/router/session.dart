import 'dart:async';

import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the user is in the app lifecycle. The router redirects from this.
enum AppSession { launching, signedOut, needsOnboarding, ready }

/// Derives [AppSession] from Supabase Auth and the profile's
/// `onboarding_complete` flag.
///
/// While launching it ignores auth events until the splash calls
/// [finishLaunch], so the splash always shows for its full time.
class SessionNotifier extends Notifier<AppSession> {
  SessionNotifier([this._initial = AppSession.launching]);

  final AppSession _initial;
  bool _launched = false;

  /// Bumped on every resolve, so a slow profile read never overwrites a
  /// newer auth event (for example a sign out while it was loading).
  int _resolveSeq = 0;

  @override
  AppSession build() {
    _launched = _initial != AppSession.launching;
    final sub = ref.watch(authRepositoryProvider).userChanges.listen((user) {
      if (_launched) unawaited(_resolve(user));
    });
    ref.onDispose(sub.cancel);
    return _initial;
  }

  /// Splash finished: route by the saved session, if any.
  Future<void> finishLaunch() async {
    _launched = true;
    await _resolve(ref.read(authRepositoryProvider).currentUser);
  }

  Future<void> _resolve(AuthUser? user) async {
    final seq = ++_resolveSeq;
    if (user == null) {
      state = AppSession.signedOut;
      return;
    }
    var onboarded = false;
    try {
      onboarded = await ref
          .read(profileRepositoryProvider)
          .isOnboardingComplete(user.id);
    } on Object {
      // Offline or the profile is not readable yet: onboarding is safe to
      // show again, it only sets the flag.
      onboarded = false;
    }
    if (!ref.mounted || seq != _resolveSeq) return;
    state = onboarded ? AppSession.ready : AppSession.needsOnboarding;
  }

  /// Saves the onboarding answers (name, currency) and opens the app.
  /// Throws if the profile could not be saved, so the screen can say so.
  Future<void> completeOnboarding({String? name, String? currencyCode}) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user != null) {
      await ref
          .read(profileRepositoryProvider)
          .completeOnboarding(
            user.id,
            displayName: name,
            currencyCode: currencyCode,
          );
    }
    if (ref.mounted) state = AppSession.ready;
  }

  Future<void> signOut() async {
    _resolveSeq++;
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on AuthFailure {
      // Supabase clears the local session even when the server call fails,
      // so the user is signed out on this device either way.
    }
    if (ref.mounted) state = AppSession.signedOut;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, AppSession>(
  SessionNotifier.new,
);
