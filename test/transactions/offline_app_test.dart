import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/data/offline_household_repository.dart';
import 'package:athena/features/profile/data/offline_profile_repository.dart';
import 'package:athena/features/transactions/data/money_change.dart';
import 'package:athena/features/transactions/data/offline_money_repository.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_athena.dart';
import '../helpers/fake_backend.dart';
import '../helpers/fake_money_server.dart';

/// One phone and the server behind it, through the real screens.
class _Phone {
  _Phone(this.tester);

  final WidgetTester tester;
  final notes = FakePhoneNotes();
  final auth = FakeAuthRepository(
    signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
  );
  final server = FakeMoneyServer('u1');
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = 'Andrea';
  late final houses = FakeHouseholdRepository(auth);

  set offline(bool off) {
    server.offline = off;
    profiles.offline = off;
    houses.offline = off;
  }

  /// Opens the app, or closes and opens it again.
  Future<void> open({bool dark = false}) async {
    if (dark) profiles.dark.add('u1');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: fakeBackend(
          auth: auth,
          notes: notes,
          profiles: OfflineProfileRepository(profiles, notes),
          household: OfflineHouseholdRepository(
            houses,
            notes,
            userId: () => 'u1',
          ),
          money: OfflineMoneyRepository(
            userId: 'u1',
            server: server,
            notes: notes,
          ),
          initial: AppSession.ready,
        ),
        child: const AthenaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> go(String tab) async {
    GoRouter.of(tester.element(find.byType(SyncWatcher))).go(tab);
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder what) async {
    await tester.tap(what.hitTestable().last);
    await tester.pumpAndSettle();
  }

  Future<void> addExpense(String digits) async {
    await tap(find.byType(HomeAddButton));
    for (final d in digits.split('')) {
      await tester.tap(
        find.descendant(of: find.byType(SheetKeypad), matching: find.text(d)),
      );
      await tester.pump();
    }
    await tap(find.text(AppStrings.categoryHint));
    await tap(find.text('food'));
    await tap(find.text(AppStrings.addExpenseButton));
  }
}

Finder _strip({bool offline = true, int changes = 0}) => find.text(
  AppStrings.syncStatus(offline: offline, asking: false, changes: changes),
);

void main() {
  Future<_Phone> phone(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    final p = _Phone(tester);
    await p.open();
    return p;
  }

  testWidgets('online nothing about syncing shows', (tester) async {
    final p = await phone(tester);
    await p.addExpense('125');
    for (final tab in [
      AppRoutes.home,
      AppRoutes.wallet,
      AppRoutes.statistics,
    ]) {
      await p.go(tab);
      expect(find.text(AppStrings.waitingToSync), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SyncStrip),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
    }
    expect(find.text(AppStrings.savedOnPhone), findsNothing);
    expect(p.server.of(MoneyTable.expenses), hasLength(1));
  });

  testWidgets('add offline, close, open offline, then sync once', (
    tester,
  ) async {
    final p = await phone(tester);
    p.offline = true;
    await p.addExpense('125');

    // It shows right away, marked, and Athena says where it is.
    expect(find.byType(AddEntrySheet), findsNothing);
    expect(find.text(AppStrings.savedOnPhone), findsOneWidget);
    expect(_strip(changes: 1).hitTestable(), findsOneWidget);
    expect(find.text('₱ 125.00'), findsOneWidget);
    expect(
      find.textContaining(AppStrings.waitingToSync, findRichText: true),
      findsWidgets,
    );
    expect(p.server.of(MoneyTable.expenses), isEmpty);

    // The app is closed and opened with still no internet.
    await p.open();
    expect(_strip(changes: 1).hitTestable(), findsOneWidget);
    for (final tab in [AppRoutes.wallet, AppRoutes.statistics]) {
      await p.go(tab);
      expect(_strip(changes: 1).hitTestable(), findsOneWidget);
      expect(
        find
            .textContaining(AppStrings.waitingToSync, findRichText: true)
            .hitTestable(),
        findsWidgets,
      );
    }

    // Back online: it goes by itself, and only once.
    p.offline = false;
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.changesSynced(1)), findsOneWidget);
    expect(
      find.textContaining(AppStrings.waitingToSync, findRichText: true),
      findsNothing,
    );
    expect(_strip(changes: 1), findsNothing);
    expect(
      p.server.of(MoneyTable.expenses).single['amount_minor'],
      const Money(12500).minor,
    );
  });

  testWidgets('tapping the strip, or coming back to the app, tries at once', (
    tester,
  ) async {
    final p = await phone(tester);
    p.offline = true;
    await p.open();
    expect(_strip().hitTestable(), findsOneWidget);
    await p.tap(_strip());
    expect(_strip().hitTestable(), findsOneWidget);
    p.offline = false;
    await p.tap(_strip());
    expect(_strip(), findsNothing);

    p.offline = true;
    await p.addExpense('30');
    p.offline = false;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(p.server.of(MoneyTable.expenses), hasLength(1));
    expect(_strip(changes: 1), findsNothing);
  });

  testWidgets('with a partner, My and Our spending stay offline', (
    tester,
  ) async {
    final p = await phone(tester);
    expect(find.text(AppStrings.mySpending), findsNothing);
    p.houses.store.addMember('h1', 'u2', email: 'bea@test.ph');
    p.server.of(MoneyTable.expenses).add({
      'id': 'theirs',
      'owner_id': 'u2',
      'category_id': 'food',
      'amount_minor': 32000,
      'entry_date': '2026-12-26',
      'visibility': 'shared',
    });
    await p.open();
    expect(find.text(AppStrings.mySpending), findsOneWidget);

    // Closed, and opened without internet.
    p.offline = true;
    await p.open();
    expect(_strip().hitTestable(), findsOneWidget);
    expect(find.text('₱ 320.00'), findsNothing);
    await p.tap(find.text(AppStrings.ourSpending));
    expect(find.text('₱ 320.00'), findsOneWidget);
    await p.go(AppRoutes.wallet);
    expect(find.text(AppStrings.mySpending).hitTestable(), findsOneWidget);
    expect(find.text(AppStrings.ourSpending).hitTestable(), findsOneWidget);
  });

  testWidgets('signing out with changes waiting says so', (tester) async {
    final p = await phone(tester);
    p.offline = true;
    await p.addExpense('30');
    await p.go(AppRoutes.profile);
    await tester.ensureVisible(find.text(AppStrings.signOut));
    await p.tap(find.text(AppStrings.signOut));
    expect(find.textContaining(AppStrings.signOutWaiting(1)), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 1400);
    addTearDown(tester.view.reset);
    final p = _Phone(tester);
    p.server.of(MoneyTable.expenses).add({
      'id': 'e1',
      'owner_id': 'u1',
      'category_id': 'food',
      'amount_minor': 500,
      'entry_date': '2026-12-26',
      'visibility': 'private',
    });
    await p.open();
    p.offline = true;
    await p.open();
    for (final tab in [
      AppRoutes.home,
      AppRoutes.wallet,
      AppRoutes.statistics,
    ]) {
      await p.go(tab);
      expect(tester.takeException(), isNull);
      expect(_strip().hitTestable(), findsOneWidget);
    }
  });
}
