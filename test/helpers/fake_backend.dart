import 'dart:async';
import 'dart:typed_data';

import 'package:athena/core/router/session.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/profile/application/profile_actions.dart';
import 'package:athena/features/profile/data/photo_picker.dart';
import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'fake_athena.dart';
import 'fake_money.dart';

/// In-memory Supabase Auth stand-in. Accounts are keyed by email.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.requireVerification = true, AuthUser? signedIn})
    : _user = signedIn;

  /// Mirrors the Supabase "Confirm email" setting.
  final bool requireVerification;

  /// The code every fake email contains.
  static const String code = '123456';

  final Map<String, ({String id, String password, bool confirmed})> accounts =
      {};
  final _changes = StreamController<AuthUser?>.broadcast();
  final List<String> sentEmails = [];
  AuthUser? _user;
  int _nextId = 1;

  /// Make the next call fail with this kind, once.
  AuthFailureKind? failNext;

  void addAccount(String email, String password, {bool confirmed = true}) {
    accounts[email] = (
      id: 'user-${_nextId++}',
      password: password,
      confirmed: confirmed,
    );
  }

  void _checkFailure() {
    final kind = failNext;
    if (kind != null) {
      failNext = null;
      throw AuthFailure(kind);
    }
  }

  void _signInAs(String email) {
    _user = AuthUser(id: accounts[email]!.id, email: email);
    _changes.add(_user);
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get userChanges => _changes.stream;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) async {
    _checkFailure();
    if (accounts[email]?.confirmed ?? false) {
      throw const AuthFailure(AuthFailureKind.emailTaken);
    }
    addAccount(email, password, confirmed: !requireVerification);
    if (requireVerification) {
      sentEmails.add('signup:$email');
      return SignUpOutcome.needsVerification;
    }
    _signInAs(email);
    return SignUpOutcome.signedIn;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _checkFailure();
    final account = accounts[email];
    if (account == null || account.password != password) {
      throw const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    if (!account.confirmed) {
      throw const AuthFailure(AuthFailureKind.emailNotConfirmed);
    }
    _signInAs(email);
  }

  @override
  Future<void> verifySignUpCode({
    required String email,
    required String code,
  }) async {
    _checkFailure();
    final account = accounts[email];
    if (account == null || code != FakeAuthRepository.code) {
      throw const AuthFailure(AuthFailureKind.invalidCode);
    }
    accounts[email] = (
      id: account.id,
      password: account.password,
      confirmed: true,
    );
    _signInAs(email);
  }

  @override
  Future<void> resendSignUpCode(String email) async {
    _checkFailure();
    sentEmails.add('signup:$email');
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    _checkFailure();
    sentEmails.add('reset:$email');
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    _checkFailure();
    final account = accounts[email];
    if (account == null || code != FakeAuthRepository.code) {
      throw const AuthFailure(AuthFailureKind.invalidCode);
    }
    accounts[email] = (id: account.id, password: newPassword, confirmed: true);
    _signInAs(email);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _checkFailure();
    final email = _user?.email;
    final account = email == null ? null : accounts[email];
    if (account == null || account.password != currentPassword) {
      throw const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    accounts[email!] = (
      id: account.id,
      password: newPassword,
      confirmed: account.confirmed,
    );
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }
}

class FakeProfileRepository implements ProfileRepository {
  final Set<String> onboarded = {};

  /// A phone without internet: every call fails.
  bool offline = false;

  void _connect() {
    if (offline) throw StateError('no internet');
  }

  @override
  Future<bool> isOnboardingComplete(String userId) async {
    _connect();
    return onboarded.contains(userId);
  }

  final Map<String, String> names = {};
  final Map<String, String> currencies = {};

  final Map<String, String> avatars = {};
  final Map<String, Uint8List> files = {};
  final Set<String> notificationsOff = {};
  final Set<String> dark = {};

  @override
  Future<ProfileInfo?> fetchProfile(String userId) async {
    _connect();
    return ProfileInfo(
      displayName: names[userId] ?? '',
      currencyCode: currencies[userId] ?? 'PHP',
      avatarPath: avatars[userId],
      notificationsOn: !notificationsOff.contains(userId),
      darkMode: dark.contains(userId),
    );
  }

  @override
  Future<void> updateDisplayName(String userId, String displayName) async {
    _connect();
    names[userId] = displayName;
  }

  @override
  Future<void> setNotifications(String userId, {required bool on}) async {
    on ? notificationsOff.remove(userId) : notificationsOff.add(userId);
  }

  @override
  Future<void> setDarkMode(String userId, {required bool on}) async {
    on ? dark.add(userId) : dark.remove(userId);
  }

  @override
  Future<String> uploadAvatar(
    String userId,
    Uint8List bytes, {
    required String contentType,
  }) async {
    final path = '$userId/${files.length + 1}.${kAvatarTypes[contentType]}';
    files.remove(avatars[userId]);
    files[path] = bytes;
    avatars[userId] = path;
    return path;
  }

  @override
  Future<Uint8List> avatarBytes(String path) async =>
      files[path] ?? (throw StateError('No file at $path'));

  @override
  Future<void> completeOnboarding(
    String userId, {
    String? displayName,
    String? currencyCode,
  }) async {
    onboarded.add(userId);
    if (displayName != null) names[userId] = displayName;
    if (currencyCode != null) currencies[userId] = currencyCode;
  }
}

/// In-memory stand-in for the household tables and RPCs, shared by every
/// user in a test so two people can pair up. Mirrors the SQL rules.
class FakeHouseholdStore {
  final Map<String, ({String name, String code})> households = {};

  /// household id -> members in join order.
  final Map<String, List<HouseholdMember>> members = {};
  final Map<String, String> emails = {};
  final _changes = StreamController<String>.broadcast();
  int _next = 1;

  String? householdOf(String userId) {
    for (final e in members.entries) {
      if (e.value.any((m) => m.userId == userId)) return e.key;
    }
    return null;
  }

  String create(String userId, String name) {
    final id = 'h${_next++}';
    households[id] = (
      name: name,
      code: 'CODE${id.toUpperCase()}XXXX'.substring(0, 8),
    );
    members[id] = [
      HouseholdMember(
        userId: userId,
        role: HouseholdRole.owner,
        email: emails[userId],
      ),
    ];
    _changes.add(id);
    return id;
  }

  /// A partner joins from elsewhere (another phone).
  void addMember(String householdId, String userId, {String? email}) {
    emails[userId] = email ?? '$userId@test.ph';
    members[householdId]!.add(
      HouseholdMember(
        userId: userId,
        role: HouseholdRole.member,
        email: emails[userId],
      ),
    );
    _changes.add(householdId);
  }
}

class FakeHouseholdRepository implements HouseholdRepository {
  FakeHouseholdRepository(this.auth, [FakeHouseholdStore? store])
    : store = store ?? FakeHouseholdStore();

  final AuthRepository auth;
  final FakeHouseholdStore store;
  HouseholdFailureKind? failNext;

  /// A phone without internet: every call fails.
  bool offline = false;

  String get _me {
    if (offline) throw const HouseholdFailure(HouseholdFailureKind.network);
    final kind = failNext;
    if (kind != null) {
      failNext = null;
      throw HouseholdFailure(kind);
    }
    final user = auth.currentUser;
    if (user == null) {
      throw const HouseholdFailure(HouseholdFailureKind.unknown, 'signed out');
    }
    store.emails[user.id] = user.email ?? '${user.id}@test.ph';
    return user.id;
  }

  @override
  Future<Household?> fetchMine() async {
    final hid = store.householdOf(_me);
    if (hid == null) return null;
    final h = store.households[hid]!;
    return Household(
      id: hid,
      name: h.name,
      inviteCode: h.code,
      members: List.of(store.members[hid]!),
    );
  }

  @override
  Future<void> create(String name) async {
    final me = _me;
    if (store.householdOf(me) != null) {
      throw const HouseholdFailure(HouseholdFailureKind.alreadyInHousehold);
    }
    store.create(me, name);
  }

  @override
  Future<void> join(String code) async {
    final me = _me;
    final target = store.households.entries
        .where((e) => e.value.code == code.trim().toUpperCase())
        .map((e) => e.key)
        .firstOrNull;
    if (target == null) {
      throw const HouseholdFailure(HouseholdFailureKind.invalidCode);
    }
    final current = store.householdOf(me);
    if (current == target) return;
    if (store.members[target]!.length >= Household.maxMembers) {
      throw const HouseholdFailure(HouseholdFailureKind.householdFull);
    }
    if (current != null) {
      if (store.members[current]!.length > 1) {
        throw const HouseholdFailure(HouseholdFailureKind.alreadyInHousehold);
      }
      store.members.remove(current);
      store.households.remove(current);
    }
    store.addMember(target, me, email: store.emails[me]);
  }

  @override
  Future<void> regenerateCode() async {
    final me = _me;
    final hid = store.householdOf(me)!;
    final isOwner = store.members[hid]!.any(
      (m) => m.userId == me && m.role == HouseholdRole.owner,
    );
    if (!isOwner) throw const HouseholdFailure(HouseholdFailureKind.notOwner);
    final h = store.households[hid]!;
    store.households[hid] = (name: h.name, code: 'NEWCODE${hid.length}');
  }

  @override
  Future<void> leave() async {
    final me = _me;
    final hid = store.householdOf(me);
    if (hid == null) return;
    final list = store.members[hid]!..removeWhere((m) => m.userId == me);
    if (list.isNotEmpty && list.every((m) => m.role != HouseholdRole.owner)) {
      final first = list.first;
      list[0] = HouseholdMember(
        userId: first.userId,
        role: HouseholdRole.owner,
        email: first.email,
      );
    }
    store._changes.add(hid);
  }

  @override
  Stream<void> memberChanges(String householdId) =>
      store._changes.stream.where((id) => id == householdId);
}

/// Provider overrides that run the app on the fakes, starting at [initial].
List<Override> fakeBackend({
  required FakeAuthRepository auth,
  ProfileRepository? profiles,
  FakeHouseholdStore? households,
  HouseholdRepository? household,
  MoneyRepository? money,
  AppSession initial = AppSession.launching,
  OfflineModelService? offline,
  PhotoPicker? photos,
  FakeAthenaStore? athena,
  FakePhoneNotes? notes,
}) => [
  athenaStoreProvider.overrideWithValue(athena ?? FakeAthenaStore()),
  phoneNotesProvider.overrideWithValue(notes ?? FakePhoneNotes()),
  photoPickerProvider.overrideWithValue(photos ?? FakePhotoPicker()),
  offlineModelServiceProvider.overrideWithValue(offline ?? FakeOfflineModel()),
  moneyRepositoryProvider.overrideWithValue(money ?? FakeMoneyRepository(auth)),
  householdRepositoryProvider.overrideWithValue(
    household ?? FakeHouseholdRepository(auth, households),
  ),
  authRepositoryProvider.overrideWithValue(auth),
  profileRepositoryProvider.overrideWithValue(
    profiles ?? FakeProfileRepository(),
  ),
  sessionProvider.overrideWith(() => SessionNotifier(initial)),
];

/// Offline Athena without the real model: [installed] and [answer] are set
/// by the test, and download progress is fed through [progress].
class FakeOfflineModel implements OfflineModelService {
  FakeOfflineModel({
    this.supported = true,
    this.isInstalled = false,
    this.answer = 'Offline tip',
  });

  @override
  final bool supported;
  bool isInstalled;
  String answer;
  Object? error;
  final List<String> contexts = [];
  StreamController<double?>? progress;
  var cancelled = false;

  @override
  int get sizeBytes => 532517120;

  @override
  Future<bool> installed() async => isInstalled;

  @override
  Stream<double?> download() {
    final c = StreamController<double?>();
    progress = c;
    return c.stream;
  }

  @override
  void cancelDownload() {
    cancelled = true;
    progress?.addError(StateError('cancelled'));
    progress?.close();
  }

  @override
  Future<void> remove() async => isInstalled = false;

  @override
  Future<String> reply(List<ChatMessage> history, String context) async {
    contexts.add(context);
    if (error != null) throw error!;
    return answer;
  }
}

/// Hands back [photo] (or null: the user backed out) when asked to pick.
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker([this.photo]);

  PickedPhoto? photo;
  int picks = 0;

  /// Thrown by the next pick instead of handing back [photo].
  Object? error;

  @override
  bool get available => true;

  @override
  Future<PickedPhoto?> pick() async {
    picks++;
    final e = error;
    if (e != null) {
      error = null;
      throw e;
    }
    return photo;
  }
}
