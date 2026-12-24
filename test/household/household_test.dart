import 'package:athena/app.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/household/data/supabase_household_repository.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/segmented_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

const me = AuthUser(id: 'u-me', email: 'andrea@test.ph');

Future<FakeHouseholdStore> pumpReady(
  WidgetTester tester, {
  FakeHouseholdStore? store,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  final households = store ?? FakeHouseholdStore();
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: FakeAuthRepository(signedIn: me),
        households: households,
        initial: AppSession.ready,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return households;
}

Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.person_outline));
  await tester.pumpAndSettle();
}

/// Profile's + button, or your partner's picture once you have one.
Future<void> openPartnerSheet(WidgetTester tester) async {
  final plus = find.bySemanticsLabel(AppStrings.addPartner);
  await tester.tap(
    plus.evaluate().isNotEmpty
        ? plus
        : find.bySemanticsLabel(AppStrings.partnerPhoto),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('domain', () {
    test('members fall back to the email name', () {
      const named = HouseholdMember(
        userId: 'a',
        role: HouseholdRole.owner,
        displayName: 'Andrea',
        email: 'x@y.ph',
      );
      const unnamed = HouseholdMember(
        userId: 'b',
        role: HouseholdRole.member,
        email: 'bea.cruz@test.ph',
      );
      expect(named.label, 'Andrea');
      expect(unnamed.label, 'bea.cruz');
      expect(unnamed.initial, 'B');
    });

    test('RPC errors map to friendly kinds', () {
      const k = SupabaseHouseholdRepository.kindFor;
      expect(k('invalid invite code'), HouseholdFailureKind.invalidCode);
      expect(
        k('already in a household'),
        HouseholdFailureKind.alreadyInHousehold,
      );
      expect(
        k('only the household owner can do this'),
        HouseholdFailureKind.notOwner,
      );
      expect(k('household is full'), HouseholdFailureKind.householdFull);
      expect(k('boom'), HouseholdFailureKind.unknown);
    });
  });

  testWidgets('a new user gets a solo household and no toggle', (tester) async {
    final store = await pumpReady(tester);
    expect(store.householdOf(me.id), isNotNull);
    expect(
      store.members[store.householdOf(me.id)]!.single.role,
      HouseholdRole.owner,
    );
    expect(find.text('My spending'), findsNothing);
    expect(find.text('Hello!'), findsOneWidget);
  });

  testWidgets('the partner sheet shows and copies the invite code', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final store = await pumpReady(tester);
    final code = store.households[store.householdOf(me.id)]!.code;
    await openProfile(tester);
    expect(find.bySemanticsLabel(AppStrings.addPartner), findsOneWidget);

    await openPartnerSheet(tester);
    expect(find.text('YOUR INVITATION CODE'), findsOneWidget);
    expect(find.text(code), findsOneWidget);
    expect(find.text('Share this with your partner to join.'), findsOneWidget);
    expect(find.text('Join with code'), findsOneWidget);

    await tester.tap(find.byTooltip('Copy code'));
    await tester.pumpAndSettle();
    expect(copied, [code]);
    expect(find.text('Code copied'), findsOneWidget);
  });

  testWidgets('when the partner joins, Home greets and shows the toggle', (
    tester,
  ) async {
    final store = await pumpReady(tester);
    final hid = store.householdOf(me.id)!;
    expect(find.text('My spending'), findsNothing);

    store.addMember(hid, 'u-bea', email: 'bea@test.ph');
    await tester.pumpAndSettle();

    expect(find.text('You are now with your partner!'), findsOneWidget);
    expect(find.text('My spending'), findsOneWidget);
    expect(find.text('Our spending'), findsOneWidget);

    await tester.tap(find.text('Our spending'));
    await tester.pumpAndSettle();
    final tabs = tester.widget<SegmentedTabs>(find.byType(SegmentedTabs));
    expect(tabs.selectedIndex, 1);

    await openProfile(tester);
    expect(find.text('andrea'), findsNWidgets(2)); // profile card and field
    expect(find.bySemanticsLabel(AppStrings.addPartner), findsNothing);
    expect(find.text('B'), findsOneWidget); // bea's picture: her initial
    await openPartnerSheet(tester);
    expect(find.text('bea'), findsOneWidget);
    expect(find.text('You · Owner'), findsOneWidget);
  });

  testWidgets('joining with a code moves a solo user into the household', (
    tester,
  ) async {
    final store = FakeHouseholdStore()..emails['u-alex'] = 'alex@test.ph';
    final alexHome = store.create('u-alex', 'Alex & Andrea');
    final alexCode = store.households[alexHome]!.code;

    await pumpReady(tester, store: store);
    final solo = store.householdOf(me.id);
    expect(solo, isNot(alexHome));

    await openProfile(tester);
    await openPartnerSheet(tester);
    await tester.tap(find.text('Join with code'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, "Partner's code"),
      'nope1234',
    );
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(find.textContaining("doesn't match any household"), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, "Partner's code"),
      alexCode.toLowerCase(),
    );
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    expect(store.householdOf(me.id), alexHome);
    expect(store.households.containsKey(solo), isFalse);
    expect(find.text('Join with code'), findsNothing);
    expect(find.text('Leave household'), findsOneWidget);
  });

  testWidgets('a household of two turns a third person away', (tester) async {
    final store = FakeHouseholdStore()..emails['u-alex'] = 'alex@test.ph';
    final full = store.create('u-alex', 'Alex & Bea');
    store.addMember(full, 'u-bea', email: 'bea@test.ph');
    final code = store.households[full]!.code;

    await pumpReady(tester, store: store);
    final solo = store.householdOf(me.id);

    await openProfile(tester);
    await openPartnerSheet(tester);
    await tester.tap(find.text('Join with code'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, "Partner's code"),
      code,
    );
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    expect(find.textContaining('already has two people'), findsOneWidget);
    expect(store.members[full]!.length, 2);
    expect(store.householdOf(me.id), solo);
  });

  testWidgets('once paired, the sheet shows the two of you, not a code', (
    tester,
  ) async {
    final store = await pumpReady(tester);
    final hid = store.householdOf(me.id)!;
    final code = store.households[hid]!.code;
    store.addMember(hid, 'u-bea', email: 'bea@test.ph');
    await tester.pumpAndSettle();

    await openProfile(tester);
    await openPartnerSheet(tester);
    expect(find.text('YOUR HOUSEHOLD'), findsOneWidget);
    expect(find.text(code), findsNothing);
    expect(find.text('Join with code'), findsNothing);
    expect(find.text('Make a new code'), findsNothing);
    expect(find.text('bea'), findsWidgets);
  });

  testWidgets('leaving goes back to a solo household', (tester) async {
    final store = FakeHouseholdStore()..emails['u-alex'] = 'alex@test.ph';
    final shared = store.create('u-alex', 'Alex & Andrea');
    store.addMember(shared, me.id, email: me.email);

    await pumpReady(tester, store: store);
    expect(find.text('My spending'), findsOneWidget);

    await openProfile(tester);
    await openPartnerSheet(tester);
    await tester.ensureVisible(find.text('Leave household'));
    await tester.tap(find.text('Leave household'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this household?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();

    expect(store.members[shared]!.map((m) => m.userId), ['u-alex']);
    final mine = store.householdOf(me.id);
    expect(mine, isNot(shared));
    expect(store.members[mine]!.single.role, HouseholdRole.owner);
  });
}
