import 'dart:async';

import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [HouseholdRepository] on the Phase 3 schema: reads go through RLS, and
/// create / join / new code go through the security-definer RPCs.
class SupabaseHouseholdRepository implements HouseholdRepository {
  SupabaseHouseholdRepository(this._db);

  final SupabaseClient _db;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) {
      throw const HouseholdFailure(HouseholdFailureKind.unknown, 'signed out');
    }
    return id;
  }

  @override
  Future<Household?> fetchMine() => _guard(() async {
    final mine = await _db
        .from('household_members')
        .select('household_id, households(id, name, invite_code)')
        .eq('user_id', _uid)
        .maybeSingle();
    if (mine == null) return null;
    final h = mine['households'] as Map<String, dynamic>;
    final rows = await _db
        .from('household_members')
        .select('user_id, role, joined_at, profiles(display_name, email)')
        .eq('household_id', h['id'] as String)
        .order('joined_at');
    return Household(
      id: h['id'] as String,
      name: h['name'] as String,
      inviteCode: h['invite_code'] as String,
      members: [
        for (final r in rows)
          HouseholdMember(
            userId: r['user_id'] as String,
            role: r['role'] == 'owner'
                ? HouseholdRole.owner
                : HouseholdRole.member,
            displayName:
                (r['profiles'] as Map<String, dynamic>?)?['display_name']
                    as String? ??
                '',
            email:
                (r['profiles'] as Map<String, dynamic>?)?['email'] as String?,
          ),
      ],
    );
  });

  @override
  Future<void> create(String name) => _guard(
    () =>
        _db.rpc<dynamic>('create_household', params: {'household_name': name}),
  );

  @override
  Future<void> join(String code) =>
      _guard(() => _db.rpc<dynamic>('join_household', params: {'code': code}));

  @override
  Future<void> regenerateCode() =>
      _guard(() => _db.rpc<dynamic>('regenerate_invite_code'));

  @override
  Future<void> leave() => _guard(() => _db.rpc<dynamic>('leave_household'));

  @override
  Stream<void> memberChanges(String householdId) {
    late final RealtimeChannel channel;
    late final StreamController<void> controller;
    controller = StreamController<void>(
      onListen: () {
        channel = _db
            .channel('household-members-$householdId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'household_members',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'household_id',
                value: householdId,
              ),
              callback: (_) => controller.add(null),
            )
            .subscribe();
      },
      onCancel: () => _db.removeChannel(channel),
    );
    return controller.stream;
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await withFreshSession(_db, call);
    } on PostgrestException catch (e) {
      throw HouseholdFailure(kindFor(e.message), e.message);
    } on AuthRetryableFetchException catch (e) {
      throw HouseholdFailure(HouseholdFailureKind.network, e.message);
    } on TimeoutException catch (e) {
      throw HouseholdFailure(HouseholdFailureKind.network, e.message);
    } on HouseholdFailure {
      rethrow;
    } on Exception catch (e) {
      // Offline shows up as http's ClientException or a SocketException.
      final text = e.toString();
      final offline =
          text.contains('ClientException') || text.contains('SocketException');
      throw HouseholdFailure(
        offline ? HouseholdFailureKind.network : HouseholdFailureKind.unknown,
        text,
      );
    }
  }

  /// The RPCs raise these exact messages (see the migration).
  static HouseholdFailureKind kindFor(String message) {
    final m = message.toLowerCase();
    if (m.contains('already in a household')) {
      return HouseholdFailureKind.alreadyInHousehold;
    }
    if (m.contains('household is full')) {
      return HouseholdFailureKind.householdFull;
    }
    if (m.contains('invalid invite code')) {
      return HouseholdFailureKind.invalidCode;
    }
    if (m.contains('only the household owner')) {
      return HouseholdFailureKind.notOwner;
    }
    if (m.contains('failed host lookup') || m.contains('socket')) {
      return HouseholdFailureKind.network;
    }
    return HouseholdFailureKind.unknown;
  }
}
