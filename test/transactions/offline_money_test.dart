import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/transactions/data/money_change.dart';
import 'package:athena/features/transactions/data/offline_money_repository.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_athena.dart';
import '../helpers/fake_money_server.dart';

const _peso = 100;
final _day = CalendarDate(2026, 12, 26);

void main() {
  late FakeMoneyServer server;
  late FakePhoneNotes notes;
  late DateTime now;
  late OfflineMoneyRepository money;

  /// The app opened (again) on the same phone.
  OfflineMoneyRepository open({String user = 'u1'}) => OfflineMoneyRepository(
    userId: user,
    server: server,
    notes: notes,
    clock: () => now,
    patience: const Duration(milliseconds: 40),
    timeout: const Duration(milliseconds: 400),
  );

  setUp(() {
    server = FakeMoneyServer('u1');
    notes = FakePhoneNotes();
    now = DateTime.utc(2026, 12, 26, 9);
    money = open();
  });

  Future<void> budget(int pesos) => money.addBudget(
    householdId: 'h1',
    amount: Money(pesos * _peso),
    period: PeriodType.weekly,
    shared: false,
  );
  Future<void> expense(int pesos) => money.addExpense(
    householdId: 'h1',
    categoryId: 'food',
    amount: Money(pesos * _peso),
    date: _day,
    shared: false,
  );
  Future<ToPayItem> bill() async {
    await money.addToPay(
      householdId: 'h1',
      name: 'Internet',
      amount: const Money(1500 * _peso),
      dueDate: _day,
      shared: true,
    );
    return (await money.load()).toPayItems.single;
  }

  Future<void> pay(ToPayItem item, {bool paid = true}) => money.setToPayPaid(
    item: item,
    householdId: 'h1',
    categoryId: 'bills',
    paid: paid,
  );

  group('online', () {
    test('a change goes straight to the server, nothing waits', () async {
      await money.load();
      await budget(500);
      final snap = await money.load();
      expect(server.of(MoneyTable.budgets), hasLength(1));
      expect(snap.budgets.single.amount, const Money(500 * _peso));
      expect(snap.sync.upToDate, isTrue);
      expect(notes.notes, isNot(contains('money.waiting.u1')));
      expect(notes.notes, contains('money.rows.u1'));
    });

    test('what the server refuses is told at once and not kept', () async {
      await money.load();
      server.failNext = const MoneyFailure(
        MoneyFailureKind.notAllowed,
        'no',
        true,
      );
      await expectLater(expense(20), throwsA(isA<MoneyFailure>()));
      final snap = await money.load();
      expect(snap.expenses, isEmpty);
      expect(snap.sync.upToDate, isTrue);
    });

    test('even when another job picked the change up first', () async {
      await money.load();
      server
        ..slow = Completer()
        ..failNext = const MoneyFailure(MoneyFailureKind.notAllowed, '', true);
      final loading = money.load();
      final adding = expectLater(expense(20), throwsA(isA<MoneyFailure>()));
      await pumpEventQueue();
      server.slow!.complete();
      server.slow = null;
      await adding;
      expect((await loading).sync.refused, isEmpty);
    });
  });

  group('offline', () {
    test('a budget is kept, shown, and sent once when back online', () async {
      await money.load();
      server.offline = true;
      await budget(500);
      final offline = money.saved!;
      expect(offline.budgets.single.amount, const Money(500 * _peso));
      expect(offline.sync.changes, 1);
      expect(offline.sync.rows, {offline.budgets.single.id});
      expect(offline.sync.behind, MoneyFailureKind.network);
      expect(server.of(MoneyTable.budgets), isEmpty);

      server.offline = false;
      final online = await money.load();
      expect(online.sync.upToDate, isTrue);
      expect(online.sync.sent, 1);
      expect(online.budgets.single.id, offline.budgets.single.id);
      expect(server.of(MoneyTable.budgets), hasLength(1));
      // Told once.
      expect((await money.load()).sync.sent, 0);
    });

    test('it survives closing the app, and opens without internet', () async {
      await expense(10);
      await money.load();
      server.offline = true;
      await expense(20);
      money.close();

      money = open();
      final snap = await money.load();
      expect(snap.expenses.map((e) => e.amount.minor), [1000, 2000]);
      expect(snap.expenseCategories, isNotEmpty);
      expect(snap.sync.changes, 1);

      server.offline = false;
      expect((await money.load()).sync.upToDate, isTrue);
      expect(server.of(MoneyTable.expenses), hasLength(2));
    });

    test('an answer that got lost does not save it twice', () async {
      await money.load();
      server.loseAnswers = true;
      await expense(20);
      expect(server.of(MoneyTable.expenses), hasLength(1));
      expect(money.saved!.sync.changes, 1);
      money.close();

      server.loseAnswers = false;
      money = open();
      final snap = await money.load();
      expect(snap.expenses, hasLength(1));
      expect(server.of(MoneyTable.expenses), hasLength(1));
    });

    test('keeps the day and time it was made', () async {
      await money.load();
      server.offline = true;
      await expense(20);
      now = now.add(const Duration(days: 2));
      server.offline = false;
      await money.load();
      final row = server.of(MoneyTable.expenses).single;
      expect(row['entry_date'], '2026-12-26');
      expect(row['created_at'], '2026-12-26T09:00:00.000Z');
    });

    test('changes go in order: add, edit, delete, undo', () async {
      await money.load();
      server.offline = true;
      await expense(20);
      await expense(30);
      final [first, second] = money.saved!.expenses;
      await money.updateEntry(
        first,
        income: false,
        categoryId: 'bills',
        amount: const Money(2500),
        shared: true,
      );
      await money.deleteEntry(second, income: false);
      expect(money.saved!.expenses.map((e) => e.amount.minor), [2500]);
      await money.restoreEntry(second, income: false, householdId: 'h1');
      expect(money.saved!.expenses.map((e) => e.amount.minor), [2500, 3000]);
      expect(money.saved!.sync.changes, 5);

      server.offline = false;
      final snap = await money.load();
      expect(snap.sync.sent, 5);
      expect(snap.expenses.map((e) => e.amount.minor), [2500, 3000]);
      expect(server.of(MoneyTable.expenses).first['visibility'], 'shared');
    });

    test('a bill is paid and unpaid with its expense', () async {
      await money.load();
      final internet = await bill();
      server.offline = true;
      await pay(internet);
      var snap = money.saved!;
      expect(snap.toPayItems.single.isPaid, isTrue);
      expect(snap.expenses.single.billId, internet.id);
      expect(snap.sync.changes, 1);
      await pay(snap.toPayItems.single, paid: false);
      snap = money.saved!;
      expect(snap.toPayItems.single.isPaid, isFalse);
      expect(snap.expenses, isEmpty);

      server.offline = false;
      await money.load();
      expect(server.of(MoneyTable.expenses), isEmpty);
      expect(server.of(MoneyTable.toPay).single['paid_at'], isNull);
    });

    test('a bill your partner paid meanwhile is not counted twice', () async {
      await money.load();
      final internet = await bill();
      server.offline = true;
      await pay(internet);

      // Their phone.
      server.of(MoneyTable.toPay).single['paid_at'] = '2026-12-26T10:00:00Z';
      server.of(MoneyTable.expenses).add({
        'id': 'theirs',
        'owner_id': 'u2',
        'category_id': 'bills',
        'amount_minor': 1500 * _peso,
        'entry_date': '2026-12-26',
        'visibility': 'shared',
        'note': paidBillNote(internet.id),
      });
      server.offline = false;
      final snap = await money.load();
      expect(snap.expenses.map((e) => e.id), ['theirs']);
      expect(snap.sync.refused, [MoneyRefusal.alreadyPaid]);
      expect(snap.sync.upToDate, isTrue);
    });

    test('paying again after a lost answer is not "already paid"', () async {
      await money.load();
      final internet = await bill();
      server.loseAnswers = true;
      await pay(internet);
      expect(server.of(MoneyTable.expenses), isEmpty);
      server.loseAnswers = false;
      final snap = await money.load();
      expect(snap.sync.refused, isEmpty);
      expect(snap.sync.sent, 1);
      expect(snap.expenses.single.billId, internet.id);
    });

    test('a goal, a saving in it, and deleting it', () async {
      await money.load();
      server.offline = true;
      await money.addGoal(
        householdId: 'h1',
        name: 'Baguio',
        target: const Money(5000 * _peso),
        firstSaving: const Money(100 * _peso),
        shared: false,
      );
      final goal = money.saved!.goals.single;
      await money.addToGoal(goalId: goal.id, amount: const Money(5000));
      expect(money.saved!.contributions.map((c) => c.amount.minor), [
        10000,
        5000,
      ]);
      expect(money.saved!.sync.rows, contains(goal.id));

      server.offline = false;
      await money.load();
      expect(server.of(MoneyTable.savings), hasLength(2));

      server.offline = true;
      await money.deleteGoal(goal.id);
      expect(money.saved!.goals, isEmpty);
      expect(money.saved!.contributions, isEmpty);
    });

    test('a change to something deleted meanwhile does not hold up the '
        'rest', () async {
      await money.load();
      final internet = await bill();
      server.offline = true;
      await money.updateToPay(internet.copyWith(name: 'Fibre'));
      await expense(20);
      server.of(MoneyTable.toPay).clear();
      server.offline = false;
      final snap = await money.load();
      expect(snap.sync.refused, [MoneyRefusal.gone]);
      expect(snap.sync.sent, 1);
      expect(snap.toPayItems, isEmpty);
      expect(snap.expenses, hasLength(1));
    });

    test('a server in trouble keeps the change, and still loads', () async {
      await money.load();
      server.failNext = const MoneyFailure(MoneyFailureKind.unknown, '503');
      await expense(20);
      expect(money.saved!.sync.changes, 1);
      server.failNext = const MoneyFailure(MoneyFailureKind.unknown, '503');
      final stuck = await money.load();
      expect(stuck.sync.changes, 1);
      expect(stuck.sync.behind, isNull);
      expect(stuck.expenses, hasLength(1));
      expect((await money.load()).sync.upToDate, isTrue);
      expect(server.of(MoneyTable.expenses), hasLength(1));
    });

    test('a household joined meanwhile gets what waited', () async {
      await money.load();
      server.offline = true;
      await expense(20);
      server
        ..household = 'h2'
        ..offline = false;
      final snap = await money.load();
      expect(snap.sync.sent, 1);
      expect(server.of(MoneyTable.expenses).single['household_id'], 'h2');
    });

    test('the newest budget wins even with a slow phone clock', () async {
      server.of(MoneyTable.budgets).add({
        'id': 'old',
        'owner_id': 'u1',
        'amount_minor': 100,
        'period': 'weekly',
        'visibility': 'private',
        // An hour ahead of this phone.
        'created_at': '2026-12-26T10:00:00Z',
      });
      await money.load();
      server.offline = true;
      await budget(500);
      await budget(700);
      final times = [for (final b in money.saved!.budgets) b.createdAt!];
      expect(times[1].isAfter(times[0]), isTrue);
      expect(times[2].isAfter(times[1]), isTrue);
    });

    test(
      'without figures on the phone it says so, and keeps nothing',
      () async {
        server.offline = true;
        await expectLater(money.load(), throwsA(isA<MoneyFailure>()));
        await expectLater(expense(20), throwsA(isA<MoneyFailure>()));
        expect(notes.notes, isNot(contains('money.waiting.u1')));
        server.offline = false;
        expect((await money.load()).expenses, isEmpty);
      },
    );

    test('waiting changes stay with whoever made them', () async {
      await money.load();
      server.offline = true;
      await expense(20);
      money.close();
      server.offline = false;

      final other = open(user: 'u2');
      expect((await other.load()).sync.upToDate, isTrue);
      expect(server.of(MoneyTable.expenses), isEmpty);

      money = open();
      await money.load();
      expect(server.of(MoneyTable.expenses).single['owner_id'], 'u1');
    });
  });

  group('a weak connection', () {
    test('nobody waits long, and it gets through by itself', () async {
      await money.load();
      server.slow = Completer();
      final watch = Stopwatch()..start();
      await expense(20);
      expect(watch.elapsedMilliseconds, lessThan(300));
      final sync = money.saved!.sync;
      expect(sync.changes, 1);
      expect(sync.asking, isTrue);
      // Slow is not offline.
      expect(sync.behind, isNull);

      final told = money.late.first;
      server.slow!.complete();
      server.slow = null;
      await told;
      expect(server.of(MoneyTable.expenses), hasLength(1));
      final after = money.saved!.sync;
      expect(after.sent, 1);
      expect(after.upToDate, isTrue);
      expect(after.asking, isFalse);
    });

    test('late figures replace the old ones, or it says offline', () async {
      await money.load();
      for (final works in [true, false]) {
        server.slow = Completer();
        final early = await money.load();
        expect(early.sync.asking, isTrue);
        final told = money.late.first;
        server.offline = !works;
        server.slow!.complete();
        server.slow = null;
        await told;
        final late = money.saved!.sync;
        expect(late.asking, isFalse);
        expect(late.behind, works ? null : MoneyFailureKind.network);
      }
    });

    test('asking again and again does not pile up', () async {
      await money.load();
      final before = server.loads;
      server.slow = Completer();
      for (var i = 0; i < 6; i++) {
        await money.load();
      }
      server.slow!.complete();
      server.slow = null;
      await money.load();
      expect(server.loads - before, lessThanOrEqualTo(3));
    });
  });
}
