import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Name given to the automatic solo household.
const String kDefaultHouseholdName = 'Our Household';

/// The signed-in user's household, or null. Reloads when the session
/// changes and when someone joins or leaves (Supabase Realtime).
class HouseholdController extends AsyncNotifier<Household?> {
  @override
  Future<Household?> build() async {
    final session = ref.watch(sessionProvider);
    if (session == AppSession.launching || session == AppSession.signedOut) {
      return null;
    }
    final repo = ref.read(householdRepositoryProvider);
    var household = await repo.fetchMine();
    if (household == null && session == AppSession.ready) {
      // Every money row needs a household, so a solo user gets their own.
      // Joining a partner later brings its rows along (see the
      // household_join_and_leave migration).
      try {
        await repo.create(kDefaultHouseholdName);
        household = await repo.fetchMine();
      } on HouseholdFailure {
        // Offline: Profile offers "Create a household" to try again.
      }
    }
    if (household != null) {
      final sub = repo.memberChanges(household.id).listen((_) => refresh());
      ref.onDispose(sub.cancel);
    }
    return household;
  }

  /// Reloads, and greets on Home if a partner just arrived.
  Future<void> refresh() async {
    final before = state.value;
    final after = await ref.read(householdRepositoryProvider).fetchMine();
    if (!ref.mounted) return;
    if (before != null && !before.hasPartner && (after?.hasPartner ?? false)) {
      ref.read(partnerGreetingProvider.notifier).show();
    }
    // A new household id needs a new Realtime subscription: rebuild.
    if (before?.id != after?.id) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(after);
  }

  Future<void> create(String name) async {
    await ref.read(householdRepositoryProvider).create(name);
    ref.invalidateSelf();
    await future;
  }

  Future<void> join(String code) async {
    await ref.read(householdRepositoryProvider).join(code);
    ref.read(partnerGreetingProvider.notifier).show();
    ref.invalidateSelf();
    await future;
  }

  Future<void> regenerateCode() async {
    await ref.read(householdRepositoryProvider).regenerateCode();
    await refresh();
  }

  Future<void> leave() async {
    await ref.read(householdRepositoryProvider).leave();
    ref.read(scopeProvider.notifier).select(Scope.mine);
    ref.invalidateSelf();
    await future;
  }
}

final householdProvider =
    AsyncNotifierProvider<HouseholdController, Household?>(
      HouseholdController.new,
    );

/// "My spending" vs "Our spending" on the dashboard.
class ScopeNotifier extends Notifier<Scope> {
  @override
  Scope build() => Scope.mine;

  void select(Scope scope) => state = scope;
}

final scopeProvider = NotifierProvider<ScopeNotifier, Scope>(ScopeNotifier.new);

/// The scope the screens should use: "ours" only once a partner has
/// joined, otherwise always "mine".
final effectiveScopeProvider = Provider<Scope>((ref) {
  final hasPartner = ref.watch(householdProvider).value?.hasPartner ?? false;
  return hasPartner ? ref.watch(scopeProvider) : Scope.mine;
});

/// Shows "You are now with your partner!" on Home after pairing, until the
/// user dismisses it or restarts the app.
class PartnerGreetingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void show() => state = true;

  void dismiss() => state = false;
}

final partnerGreetingProvider = NotifierProvider<PartnerGreetingNotifier, bool>(
  PartnerGreetingNotifier.new,
);

/// The signed-in user's id, or null. Follows sign in and sign out.
final currentUserIdProvider = Provider<String?>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(authRepositoryProvider).currentUser?.id;
});
