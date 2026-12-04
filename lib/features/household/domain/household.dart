/// A shared household (Roadmap Phase 5): you and your partner.
class Household {
  const Household({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.members,
  });

  final String id;
  final String name;

  /// 8 characters, no look-alikes (no 0/O, 1/I/L). Case-insensitive.
  final String inviteCode;
  final List<HouseholdMember> members;

  /// A household is two partners at most (enforced by join_household).
  static const int maxMembers = 2;

  /// True once someone besides the creator has joined.
  bool get hasPartner => members.length > 1;

  HouseholdMember? memberFor(String userId) {
    for (final m in members) {
      if (m.userId == userId) return m;
    }
    return null;
  }
}

enum HouseholdRole { owner, member }

class HouseholdMember {
  const HouseholdMember({
    required this.userId,
    required this.role,
    this.displayName = '',
    this.email,
  });

  final String userId;
  final HouseholdRole role;
  final String displayName;
  final String? email;

  /// Display name, else the part of the email before the @.
  String get label {
    final name = displayName.trim();
    if (name.isNotEmpty) return name;
    final e = email ?? '';
    final at = e.indexOf('@');
    return at > 0 ? e.substring(0, at) : '?';
  }

  String get initial => label.characters.first.toUpperCase();
}

enum HouseholdFailureKind {
  alreadyInHousehold,
  householdFull,
  invalidCode,
  notOwner,
  network,
  unknown,
}

class HouseholdFailure implements Exception {
  const HouseholdFailure(this.kind, [this.detail]);

  final HouseholdFailureKind kind;
  final String? detail;

  @override
  String toString() => 'HouseholdFailure($kind, $detail)';
}

/// Household data for the signed-in user. Every method throws
/// [HouseholdFailure] on error.
abstract interface class HouseholdRepository {
  /// The user's household with its members, or null if they have none.
  Future<Household?> fetchMine();

  Future<void> create(String name);

  Future<void> join(String code);

  /// Owner only: a new code; the old one stops working.
  Future<void> regenerateCode();

  /// Leaves the household. If the owner leaves, the other member becomes
  /// owner. The household and its rows stay.
  Future<void> leave();

  /// Fires when someone joins or leaves [householdId], so the partner shows
  /// up without a refresh.
  Stream<void> memberChanges(String householdId);
}

extension on String {
  Iterable<String> get characters => runes.map(String.fromCharCode);
}
