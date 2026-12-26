import 'package:athena/core/phone_copy.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/household/domain/household.dart';

/// [HouseholdRepository] that keeps the household on the phone, so the app
/// opens without internet. Joining and leaving still need it.
class OfflineHouseholdRepository implements HouseholdRepository {
  OfflineHouseholdRepository(
    this._server,
    this._notes, {
    required String? Function() userId,
  }) : _userId = userId;

  final HouseholdRepository _server;
  final PhoneNotes _notes;
  final String? Function() _userId;

  static String note(String userId) => 'household.$userId';

  late final _copy = PhoneCopy<Household>(
    notes: _notes,
    toJson: (h) => {
      'id': h.id,
      'name': h.name,
      'code': h.inviteCode,
      'members': [
        for (final m in h.members)
          {
            'id': m.userId,
            'role': m.role.name,
            'name': m.displayName,
            'email': m.email,
          },
      ],
    },
    fromJson: (j) => Household(
      id: j['id'] as String,
      name: j['name'] as String,
      inviteCode: j['code'] as String,
      members: [
        for (final m in (j['members'] as List).cast<Map<String, dynamic>>())
          HouseholdMember(
            userId: m['id'] as String,
            role: HouseholdRole.values.byName(m['role'] as String),
            displayName: m['name'] as String,
            email: m['email'] as String?,
          ),
      ],
    ),
  );

  @override
  Future<Household?> fetchMine() {
    final me = _userId();
    return me == null
        ? _server.fetchMine()
        : _copy.latest(note(me), _server.fetchMine);
  }

  /// The household is about to be another one: forget the old one, or a bad
  /// connection right after would bring it back.
  Future<void> _changed(Future<void> Function() change) async {
    await change();
    final me = _userId();
    if (me == null) return;
    try {
      await _notes.remove(note(me));
    } on Object {
      // The next answer from the server replaces it.
    }
  }

  @override
  Future<void> create(String name) => _changed(() => _server.create(name));

  @override
  Future<void> join(String code) => _changed(() => _server.join(code));

  @override
  Future<void> leave() => _changed(_server.leave);

  @override
  Future<void> regenerateCode() => _server.regenerateCode();

  @override
  Stream<void> memberChanges(String householdId) =>
      _server.memberChanges(householdId);
}
