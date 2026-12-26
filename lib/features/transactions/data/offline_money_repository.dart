import 'dart:async';
import 'dart:convert';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/new_id.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/transactions/data/money_change.dart';
import 'package:athena/features/transactions/data/money_server.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';

/// [MoneyRepository] that also works without internet.
///
/// The phone keeps the server's last rows and, in order, the changes that
/// could not be sent yet; the figures are those rows with those changes
/// done. Every change goes this way: kept first, then sent. Each new row has
/// its id from the start, so one that is sent twice is still one row.
class OfflineMoneyRepository implements MoneyRepository {
  OfflineMoneyRepository({
    required this.userId,
    required MoneyServer server,
    required PhoneNotes notes,
    DateTime Function() clock = DateTime.now,
    this.patience = const Duration(seconds: 3),
    this.timeout = const Duration(seconds: 30),
  }) : _server = server,
       _notes = notes,
       _clock = clock;

  final String userId;
  final MoneyServer _server;
  final PhoneNotes _notes;
  final DateTime Function() _clock;

  /// How long to keep someone waiting for the server when the phone can go
  /// on without it. What was asked goes on in the background.
  final Duration patience;

  /// When to give up on an answer.
  final Duration timeout;

  static String rowsNote(String userId) => 'money.rows.$userId';
  static String waitingNote(String userId) => 'money.waiting.$userId';

  /// The server's last rows, with what it has accepted since.
  MoneyRows? _rows;
  final List<MoneyChange> _changes = [];
  MoneyFailureKind? _behind;
  int _sent = 0;
  final List<MoneyRefusal> _refused = [];

  Future<void>? _opening;
  var _closed = false;

  /// The user signed out: what is waiting stays on the phone.
  void close() {
    _closed = true;
    _waitAll(null);
    unawaited(_late.close());
  }

  // --- What the phone keeps ---

  Future<void> _open() => _opening ??= () async {
    _rows = await _read(
      rowsNote(userId),
      (json) => {
        for (final MapEntry(:key, :value) in (json as Map).entries)
          key as String: [
            for (final r in value as List) (r as Map).cast<String, dynamic>(),
          ],
      },
    );
    _changes.insertAll(
      0,
      await _read(
            waitingNote(userId),
            (json) => [
              for (final c in json as List)
                MoneyChange.fromJson(c as Map<String, dynamic>),
            ],
          ) ??
          const [],
    );
  }();

  /// Null when there is no such note, or it cannot be read.
  Future<T?> _read<T>(String name, T Function(Object? json) parse) async {
    try {
      final text = await _notes.read(name);
      return text == null ? null : parse(jsonDecode(text));
    } on Object {
      return null;
    }
  }

  Future<void> _keepRows() async {
    if (_closed || _rows == null) return;
    try {
      await _notes.write(rowsNote(userId), jsonEncode(_rows));
    } on Object {
      // A full phone: the server still has them.
    }
  }

  /// False when the phone would not take it.
  Future<bool> _keepChanges() async {
    if (_closed) return false;
    try {
      await (_changes.isEmpty
          ? _notes.remove(waitingNote(userId))
          : _notes.write(waitingNote(userId), jsonEncode(_changes)));
      return true;
    } on Object {
      return false;
    }
  }

  // --- The figures ---

  @override
  MoneySnapshot? get saved => _rows == null ? null : _figures();

  /// The rows with every change done that the server does not have yet.
  MoneyRows _current() {
    final rows = {
      for (final MapEntry(:key, :value) in (_rows ?? const {}).entries)
        key: List.of(value),
    };
    for (final c in _changes) {
      for (final s in c.steps) {
        s.applyTo(rows, me: userId, at: c.at);
      }
    }
    return rows;
  }

  MoneySnapshot _figures() {
    final waiting = [
      for (final c in _changes)
        if (c.waiting) c,
    ];
    final figures = moneySnapshot(
      _current(),
      sync: MoneySync(
        behind: _behind,
        asking: _overdue > 0,
        changes: waiting.length,
        rows: {
          for (final c in waiting)
            for (final s in c.steps) ...[
              ?s.id,
              // A saving shows on its goal.
              if (s.row['goal_id'] case final String goal) goal,
            ],
        },
        sent: _sent,
        refused: List.of(_refused),
      ),
    );
    _sent = 0;
    _refused.clear();
    return figures;
  }

  @override
  Future<MoneySnapshot> load() async {
    await _open();
    final fresh = _nextRefresh ??= _inTurn(() {
      _nextRefresh = null;
      return _refresh();
    });
    if (_rows == null) {
      await fresh;
      return _figures();
    }
    try {
      await fresh.timeout(patience);
    } on TimeoutException {
      _behind = MoneyFailureKind.network;
      _goOnWithout(fresh);
    } on Object catch (e) {
      _behind = _kindOf(e);
    }
    return _figures();
  }

  final _late = StreamController<void>.broadcast();

  /// How many jobs people stopped waiting for that are not done yet.
  int _overdue = 0;

  @override
  Stream<void> get late => _late.stream;

  /// Nobody waits for [job] any more; tells [late] when it is done.
  void _goOnWithout(Future<void> job) {
    _overdue++;
    job
        .then<void>((_) {}, onError: (Object e) => _behind = _kindOf(e))
        .whenComplete(() {
          _overdue--;
          if (!_closed) _late.add(null);
        });
  }

  Future<void> _refresh() async {
    try {
      await _send();
    } on Object catch (e) {
      // A change that is stuck for another reason does not keep the figures
      // from loading.
      if (_kindOf(e) == MoneyFailureKind.network) rethrow;
    }
    final rows = await _answer(_server.load());
    if (_closed) return;
    _rows = {
      for (final MapEntry(:key, :value) in rows.entries) key: List.of(value),
    };
    _behind = null;
    await _keepRows();
  }

  /// [asked], or a network failure when the server takes too long.
  Future<T> _answer<T>(Future<T> asked) => asked.timeout(
    timeout,
    onTimeout: () =>
        throw const MoneyFailure(MoneyFailureKind.network, 'no answer'),
  );

  static MoneyFailureKind _kindOf(Object e) =>
      e is MoneyFailure ? e.kind : MoneyFailureKind.unknown;

  // --- Sending ---

  Future<void> _last = Future.value();

  /// Asked for but not begun, so that asking again meanwhile adds nothing.
  Future<void>? _nextRefresh;
  Future<void>? _nextSend;

  /// One thing at a time, so an old answer never replaces a newer one.
  Future<void> _inTurn(Future<void> Function() job) {
    final done = _last.then((_) => job());
    _last = done.then((_) {}, onError: (_) {});
    return done;
  }

  /// Sends the changes in order. Stops at the first that cannot go through
  /// now, and throws why; the rest stay on the phone for next time.
  Future<void> _send() async {
    while (_changes.isNotEmpty && !_closed) {
      final change = _changes.first;
      Object? refusal;
      try {
        while (change.steps.isNotEmpty) {
          final step = change.steps.first;
          if (!await _run(change, step)) {
            // Somebody else did it: the rest would count it twice.
            _refused.add(MoneyRefusal.alreadyPaid);
            break;
          }
          if (_closed) return;
          change.steps.remove(step);
          if (_rows case final rows?) {
            step.applyTo(rows, me: userId, at: change.at);
          }
        }
      } on Object catch (e) {
        if (!(e is MoneyFailure ? e.isFinal : e is Error)) {
          _behind = _kindOf(e);
          _waitAll(e);
          rethrow;
        }
        // It never will go through: drop it, or it would hold up the others.
        refusal = e;
      }
      if (_closed) return;
      _changes.remove(change);
      if (change.waiting) {
        if (refusal != null) {
          _refused.add(MoneyRefusal.gone);
        } else if (change.steps.isEmpty) {
          _sent++;
        }
      }
      // Whoever is still looking at the form hears of a refusal there.
      change.settle(refusal);
      // In this order: an app closed in between sends the change again,
      // which does no harm.
      await _keepRows();
      await _keepChanges();
    }
  }

  /// [why] everything has to wait.
  void _waitAll(Object? why) {
    for (final c in _changes) {
      c
        ..waiting = true
        ..settle(why);
    }
  }

  Future<bool> _run(MoneyChange change, MoneyStep step) async {
    final again = change.waiting;
    var sent = step;
    if (again && step.kind == MoneyStepKind.insert) {
      // From when it was made, not from when it got through.
      sent = step.withRow({'created_at': moneyTime(change.at), ...step.row});
    }
    try {
      return await _answer(_server.run(sent, again: again));
    } on MoneyFailure catch (e) {
      final home = sent.row['household_id'];
      if (!again || home == null || e.kind != MoneyFailureKind.notAllowed) {
        rethrow;
      }
      // Joined a partner while it waited? Then it belongs in the new home.
      final now = await _answer(_server.householdId());
      if (now == null || now == home) rethrow;
      sent = sent.withRow({...sent.row, 'household_id': now});
      return await _answer(_server.run(sent, again: again));
    }
  }

  /// Keeps a change on the phone and sends it. Done as soon as the server
  /// has it, or it is clear that it has to wait.
  Future<void> _do(List<MoneyStep> steps, {DateTime? at}) async {
    await _open();
    final change = MoneyChange(at: at ?? _clock(), steps: steps);
    _changes.add(change);
    // Without figures to add it to, nobody would see that it waits.
    final canWait = await _keepChanges() && _rows != null;
    final sending = _nextSend ??= _inTurn(() {
      _nextSend = null;
      return _send();
    });
    sending.ignore();
    Object? why;
    try {
      why = canWait
          ? await change.settled.timeout(patience)
          : await change.settled;
    } on TimeoutException {
      change.waiting = true;
      _goOnWithout(sending);
      return;
    }
    if (why == null) return;
    if (!_changes.contains(change)) throw why;
    if (canWait) {
      change.waiting = true;
      _behind = _kindOf(why);
      return;
    }
    _changes.remove(change);
    await _keepChanges();
    throw why;
  }

  // --- What people do ---

  /// Only your own bills, budgets and entries carry your id; the server
  /// checks that it is you.
  Map<String, dynamic> _new(
    String householdId, {
    required Money amount,
    required bool shared,
    String amountColumn = 'amount_minor',
  }) => {
    'id': newId(),
    'household_id': householdId,
    'owner_id': userId,
    amountColumn: amount.minor,
    'visibility': moneyVisibility(shared: shared),
  };

  static String _table({required bool income}) =>
      income ? MoneyTable.income : MoneyTable.expenses;

  @override
  Future<void> addExpense({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  }) => _do([
    MoneyStep.insert(MoneyTable.expenses, {
      ..._new(householdId, amount: amount, shared: shared),
      'category_id': categoryId,
      'entry_date': moneyDate(date),
    }),
  ]);

  @override
  Future<void> addIncome({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  }) => _do([
    MoneyStep.insert(MoneyTable.income, {
      ..._new(householdId, amount: amount, shared: shared),
      'category_id': categoryId,
      'entry_date': moneyDate(date),
    }),
  ]);

  @override
  Future<void> updateEntry(
    LedgerEntry entry, {
    required bool income,
    required String categoryId,
    required Money amount,
    required bool shared,
  }) => _do([
    MoneyStep.update(_table(income: income), entry.id, {
      'category_id': categoryId,
      'amount_minor': amount.minor,
      'visibility': moneyVisibility(shared: shared),
    }),
  ]);

  @override
  Future<void> deleteEntry(LedgerEntry entry, {required bool income}) => _do([
    MoneyStep.delete(_table(income: income), entry.id, must: true),
    if (entry.billId case final bill?) _billPaid(bill, null),
  ]);

  @override
  Future<void> restoreEntry(
    LedgerEntry entry, {
    required bool income,
    required String householdId,
  }) {
    final at = entry.createdAt ?? _clock();
    return _do([
      MoneyStep.insert(_table(income: income), {
        'id': entry.id,
        'household_id': householdId,
        'owner_id': userId,
        'category_id': entry.categoryId,
        'amount_minor': entry.amount.minor,
        'entry_date': moneyDate(entry.date),
        'visibility': entry.visibility.name,
        'created_at': moneyTime(at),
        if (entry.billId case final bill?) 'note': paidBillNote(bill),
      }),
      if (entry.billId case final bill?) _billPaid(bill, at),
    ]);
  }

  static MoneyStep _billPaid(String bill, DateTime? at, {bool once = false}) =>
      MoneyStep.update(
        MoneyTable.toPay,
        bill,
        {'paid_at': at == null ? null : moneyTime(at)},
        must: false,
        unlessSet: once ? 'paid_at' : null,
      );

  @override
  Future<void> addBudget({
    required String householdId,
    required Money amount,
    required PeriodType period,
    required bool shared,
  }) async {
    await _open();
    // The newest budget counts, so this one must be the newest even when
    // this phone's clock runs behind the server's.
    var at = _clock();
    for (final r in _current()[MoneyTable.budgets] ?? const []) {
      final other = DateTime.tryParse('${r['created_at']}');
      if (other != null && !at.isAfter(other)) {
        at = other.add(const Duration(milliseconds: 1));
      }
    }
    return _do([
      MoneyStep.insert(MoneyTable.budgets, {
        ..._new(householdId, amount: amount, shared: shared),
        'period': period.name,
        'created_at': moneyTime(at),
      }),
    ], at: at);
  }

  @override
  Future<void> addToPay({
    required String householdId,
    required String name,
    required Money amount,
    required CalendarDate dueDate,
    required bool shared,
  }) => _do([
    MoneyStep.insert(MoneyTable.toPay, {
      ..._new(householdId, amount: amount, shared: shared),
      'name': name,
      'due_date': moneyDate(dueDate),
    }),
  ]);

  @override
  Future<void> setToPayPaid({
    required ToPayItem item,
    required String householdId,
    required String categoryId,
    required bool paid,
  }) {
    final at = _clock();
    return _do([
      _billPaid(item.id, paid ? at : null, once: paid),
      if (paid)
        MoneyStep.insert(MoneyTable.expenses, {
          ..._new(
            householdId,
            amount: item.amount,
            shared: item.visibility == RowVisibility.shared,
          ),
          'category_id': categoryId,
          'entry_date': moneyDate(CalendarDate.fromDateTime(at)),
          'note': paidBillNote(item.id),
        })
      else
        // RLS lets you delete only your own expense, so a partner's payment
        // stays recorded until they unpay it themselves.
        MoneyStep.delete(
          MoneyTable.expenses,
          paidBillNote(item.id),
          column: 'note',
        ),
    ], at: at);
  }

  MoneyStep _saving(String goalId, Money amount) =>
      MoneyStep.insert(MoneyTable.savings, {
        'id': newId(),
        'goal_id': goalId,
        'user_id': userId,
        'amount_minor': amount.minor,
        'contributed_on': moneyDate(CalendarDate.fromDateTime(_clock())),
      });

  @override
  Future<void> addGoal({
    required String householdId,
    required String name,
    required Money target,
    required Money firstSaving,
    required bool shared,
  }) {
    final goal = _new(
      householdId,
      amount: target,
      shared: shared,
      amountColumn: 'target_minor',
    );
    return _do([
      MoneyStep.insert(MoneyTable.goals, {...goal, 'name': name}),
      if (firstSaving.isPositive) _saving(goal['id'] as String, firstSaving),
    ]);
  }

  @override
  Future<void> addToGoal({required String goalId, required Money amount}) =>
      _do([_saving(goalId, amount)]);

  @override
  Future<void> deleteGoal(String goalId) =>
      _do([MoneyStep.delete(MoneyTable.goals, goalId)]);

  @override
  Future<void> deleteToPay(String id) =>
      _do([MoneyStep.delete(MoneyTable.toPay, id)]);

  @override
  Future<void> updateToPay(ToPayItem item) => _do([
    MoneyStep.update(MoneyTable.toPay, item.id, {
      'name': item.name,
      'amount_minor': item.amount.minor,
      'due_date': moneyDate(item.dueDate),
      'visibility': item.visibility.name,
    }),
  ]);

  @override
  Future<void> restoreToPay(ToPayItem item, {required String householdId}) =>
      _do([
        MoneyStep.insert(MoneyTable.toPay, {
          'id': item.id,
          'household_id': householdId,
          'owner_id': userId,
          'name': item.name,
          'amount_minor': item.amount.minor,
          'due_date': moneyDate(item.dueDate),
          'visibility': item.visibility.name,
          if (item.paidAt case final at?) 'paid_at': moneyTime(at),
        }),
      ]);

  @override
  Stream<void> changes(String householdId) => _server.changes(householdId);
}
