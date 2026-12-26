import 'dart:async';

import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/household/data/offline_household_repository.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/profile/data/offline_profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_athena.dart';
import '../helpers/fake_backend.dart';

/// Supabase reports a sign-in it could not renew as an error here.
class _FlakyAuth extends FakeAuthRepository {
  _FlakyAuth() : super(signedIn: const AuthUser(id: 'u1'));

  final events = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> get userChanges => events.stream;
}

void main() {
  late FakePhoneNotes notes;
  late FakeProfileRepository server;
  late OfflineProfileRepository profiles;

  setUp(() {
    notes = FakePhoneNotes();
    server = FakeProfileRepository()
      ..onboarded.add('u1')
      ..names['u1'] = 'Andrea';
    profiles = OfflineProfileRepository(server, notes);
  });

  group('your profile', () {
    test('is there without internet, as it was last', () async {
      await profiles.fetchProfile('u1');
      await profiles.updateDisplayName('u1', 'Bea');
      await profiles.setDarkMode('u1', on: true);
      server.offline = true;
      // The app opened again.
      final kept = await OfflineProfileRepository(
        server,
        notes,
      ).fetchProfile('u1');
      expect(kept!.displayName, 'Bea');
      expect(kept.currencyCode, 'PHP');
      expect(kept.darkMode, isTrue);
      expect(kept.notificationsOn, isTrue);
    });

    test('online, the server has the last word', () async {
      await profiles.fetchProfile('u1');
      server.names['u1'] = 'Changed elsewhere';
      expect(
        (await profiles.fetchProfile('u1'))!.displayName,
        'Changed elsewhere',
      );
    });

    test('changing your name still needs internet', () async {
      await profiles.fetchProfile('u1');
      server.offline = true;
      await expectLater(
        profiles.updateDisplayName('u1', 'Bea'),
        throwsStateError,
      );
      expect((await profiles.fetchProfile('u1'))!.displayName, 'Andrea');
    });

    test('never opened online on this phone: it fails as before', () async {
      server.offline = true;
      await expectLater(profiles.fetchProfile('u1'), throwsStateError);
      await expectLater(profiles.isOnboardingComplete('u1'), throwsStateError);
    });

    test('a note that cannot be read is not used', () async {
      notes.notes[OfflineProfileRepository.profileNote('u1')] = '{"name":';
      expect((await profiles.fetchProfile('u1'))!.displayName, 'Andrea');
    });
  });

  group('your household', () {
    late FakeHouseholdRepository houses;
    late OfflineHouseholdRepository mine;

    setUp(() {
      houses = FakeHouseholdRepository(
        FakeAuthRepository(signedIn: const AuthUser(id: 'u1')),
      );
      mine = OfflineHouseholdRepository(houses, notes, userId: () => 'u1');
    });

    test('is there without internet, with your partner', () async {
      await mine.create('Home');
      houses.store.addMember('h1', 'u2', email: 'partner@test.ph');
      final online = await mine.fetchMine();
      houses.offline = true;
      final kept = await mine.fetchMine();
      expect(kept!.id, online!.id);
      expect(kept.inviteCode, online.inviteCode);
      expect(kept.hasPartner, isTrue);
      expect(kept.members.last.email, 'partner@test.ph');
      expect(kept.members.first.role, HouseholdRole.owner);
    });

    test('one you left does not come back', () async {
      await mine.create('Home');
      await mine.fetchMine();
      await mine.leave();
      houses.offline = true;
      await expectLater(mine.fetchMine(), throwsA(isA<HouseholdFailure>()));
    });
  });

  group('opening the app', () {
    late _FlakyAuth auth;
    late ProviderContainer app;

    setUp(() {
      auth = _FlakyAuth();
      app = ProviderContainer(
        overrides: fakeBackend(auth: auth, profiles: profiles, notes: notes),
      );
      addTearDown(app.dispose);
      app.listen(sessionProvider, (_, _) {});
    });

    test('without internet opens Home, not the welcome questions', () async {
      await profiles.isOnboardingComplete('u1');
      server.offline = true;
      await app.read(sessionProvider.notifier).finishLaunch();
      expect(app.read(sessionProvider), AppSession.ready);
    });

    test('a sign-in that could not be renewed keeps you in', () async {
      await app.read(sessionProvider.notifier).finishLaunch();
      auth.events.addError(StateError('no internet'));
      await pumpEventQueue();
      expect(app.read(sessionProvider), AppSession.ready);
    });

    test('signing out removes the figures, not what still waits', () async {
      await app.read(sessionProvider.notifier).finishLaunch();
      await profiles.fetchProfile('u1');
      notes.notes['money.rows.u1'] = '{}';
      notes.notes['household.u1'] = '{}';
      notes.notes['money.waiting.u1'] = '[]';
      notes.notes['money.rows.u2'] = '{}';
      await app.read(sessionProvider.notifier).signOut();
      await pumpEventQueue();
      expect(app.read(sessionProvider), AppSession.signedOut);
      expect(notes.notes.keys, {'money.waiting.u1', 'money.rows.u2'});
    });
  });
}
