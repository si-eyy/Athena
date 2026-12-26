import 'dart:async';

import 'package:athena/features/transactions/data/money_change.dart';
import 'package:athena/features/transactions/data/money_server.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';

/// The money tables in memory, with the rules of the real ones: an id is
/// used once, and only your own rows can change. [offline] is a phone with
/// no internet; [loseAnswers] is one where the change arrives but the answer
/// does not.
class FakeMoneyServer implements MoneyServer {
  FakeMoneyServer(this.userId, {this.household = 'h1'}) {
    rows[MoneyTable.categories] = [
      for (final (i, (id, kind)) in const [
        ('food', 'expense'),
        ('bills', 'expense'),
        ('salary', 'income'),
      ].indexed)
        {'id': id, 'slug': id, 'kind': kind, 'name': id, 'sort_order': i},
    ];
  }

  final String userId;

  /// The household the user is in.
  String household;
  final MoneyRows rows = {for (final t in MoneyTable.own) t: []};

  bool offline = false;
  bool loseAnswers = false;

  /// When set, answers wait for it.
  Completer<void>? slow;

  /// Thrown by the next change.
  MoneyFailure? failNext;

  int loads = 0;
  final List<MoneyStep> runs = [];
  final _changes = StreamController<void>.broadcast();

  static const _noInternet = MoneyFailure(MoneyFailureKind.network);
  static const _refused = MoneyFailure(
    MoneyFailureKind.notAllowed,
    'refused',
    true,
  );

  List<Map<String, dynamic>> of(String table) => rows[table]!;

  Future<void> _connect() async {
    await slow?.future;
    if (offline) throw _noInternet;
  }

  @override
  Future<MoneyRows> load() async {
    await _connect();
    loads++;
    return {
      for (final MapEntry(:key, :value) in rows.entries)
        key: [for (final r in value) Map.of(r)],
    };
  }

  @override
  Future<bool> run(MoneyStep step, {required bool again}) async {
    await _connect();
    final fail = failNext;
    failNext = null;
    if (fail != null) throw fail;
    final list = of(step.table);
    if (step.kind == MoneyStepKind.insert) {
      final home = step.row['household_id'];
      if (home != null && home != household) throw _refused;
      if (step.row['goal_id'] case final goal?) {
        if (!of(MoneyTable.goals).any((g) => g['id'] == goal)) throw _refused;
      }
      if (list.any((r) => r['id'] == step.row['id'])) return true;
    } else {
      final found = list.where((r) => r[step.column] == step.value);
      if (step.must && found.isEmpty) {
        if (step.kind != MoneyStepKind.delete || !again) throw _refused;
      }
      if (step.unlessSet case final column? when again && found.isNotEmpty) {
        final now = found.first[column];
        if (now != null && now != step.row[column]) return false;
      }
    }
    runs.add(step);
    step.applyTo(rows, me: userId, at: DateTime.utc(2026, 12, 26, 12));
    if (loseAnswers) throw _noInternet;
    return true;
  }

  @override
  Future<String?> householdId() async {
    await _connect();
    return household;
  }

  @override
  Stream<void> changes(String householdId) => _changes.stream;
}
