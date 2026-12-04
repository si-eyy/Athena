import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

KeypadState press(String keys, {Currency currency = kPhp, KeypadState? from}) {
  var s = from ?? const KeypadState();
  for (final k in keys.split(' ')) {
    s = keypadReduce(s, k, currency);
  }
  return s;
}

void main() {
  group('keypad reducer', () {
    test('starts at 0 and shows the currency padded', () {
      expect(const KeypadState().text, '0');
      expect(const KeypadState().display(kPhp), '₱0.00');
    });

    test('digits append and display pads decimals', () {
      final s = press('6 8 0');
      expect(s.text, '680');
      expect(s.display(kPhp), '₱680.00');
      expect(s.amount(kPhp), const Money(68000));
    });

    test('leading zeros collapse', () {
      expect(press('0 0 0').text, '0');
      expect(press('0 5').text, '5');
    });

    test('one decimal point and at most two decimals', () {
      expect(press('1 . 2 . 3').text, '1.23');
      expect(press('1 . 2 3 4').text, '1.23');
      expect(press('.').text, '0.');
      expect(press('1 2 . 5').amount(kPhp), const Money(1250));
    });

    test('at most 9 digits before the point', () {
      expect(press('1 1 1 1 1 1 1 1 1 1 1').text, '111111111');
      expect(press('1 1 1 1 1 1 1 1 1 . 5').text, '111111111.5');
    });

    test('AC resets', () {
      expect(press('1 2 3 AC').text, '0');
    });

    test('currency without decimals ignores the dot', () {
      final jpy = currencyFor('JPY');
      expect(press('1 2 . 5', currency: jpy).text, '125');
    });

    test('unknown keys are ignored', () {
      expect(press('1 x 2').text, '12');
    });

    test('thousands grouping in display', () {
      expect(press('1 2 3 4 5').display(kPhp), '₱12,345.00');
    });
  });

  group('validation', () {
    test('entry needs amount above zero and a category', () {
      expect(
        canSubmitEntry(amount: const Money(100), categoryId: 'food'),
        isTrue,
      );
      expect(canSubmitEntry(amount: Money.zero, categoryId: 'food'), isFalse);
      expect(
        canSubmitEntry(amount: const Money(100), categoryId: null),
        isFalse,
      );
    });

    test('to pay needs amount, name and due date', () {
      expect(
        canSubmitToPay(
          amount: const Money(100),
          name: 'Rent',
          dueDate: d('2026-10-30'),
        ),
        isTrue,
      );
      expect(
        canSubmitToPay(amount: const Money(100), name: ' ', dueDate: null),
        isFalse,
      );
    });

    test('goal needs a name and a target above zero', () {
      expect(canSubmitGoal(name: 'Phone', target: const Money(1)), isTrue);
      expect(canSubmitGoal(name: '', target: const Money(1)), isFalse);
      expect(canSubmitGoal(name: 'Phone', target: Money.zero), isFalse);
    });

    test('negative balance is allowed but flagged', () {
      expect(
        wouldGoNegative(
          totalBalance: const Money(100),
          expense: const Money(500),
        ),
        isTrue,
      );
      expect(
        wouldGoNegative(
          totalBalance: const Money(500),
          expense: const Money(500),
        ),
        isFalse,
      );
    });
  });

  group('budget alerts', () {
    final period = Period.containing(PeriodType.monthly, d('2026-10-18'));

    List<BudgetEvent> run(
      BudgetStatus prev,
      BudgetStatus next, {
      Set<String> fired = const {},
    }) => detectBudgetEvents(
      userId: 'me',
      period: period,
      previous: prev,
      next: next,
      nextPctBps: 8000,
      firedKeys: fired,
    );

    test('crossing the warning line fires once', () {
      final e = run(BudgetStatus.onTrack, BudgetStatus.gettingClose);
      expect(e.single.level, AlertLevel.warn);
      expect(e.single.dedupeKey, 'me:monthly:2026-10-01:warn');
    });

    test('crossing 100% fires the over level', () {
      final e = run(BudgetStatus.gettingClose, BudgetStatus.overspending);
      expect(e.single.level, AlertLevel.over);
    });

    test('jumping over both lines raises only the higher level', () {
      final e = run(BudgetStatus.onTrack, BudgetStatus.overspending);
      expect(e.length, 1);
      expect(e.single.level, AlertLevel.over);
    });

    test('no event when going down, staying, or with no budget', () {
      expect(run(BudgetStatus.overspending, BudgetStatus.onTrack), isEmpty);
      expect(
        run(BudgetStatus.gettingClose, BudgetStatus.gettingClose),
        isEmpty,
      );
      expect(run(BudgetStatus.onTrack, BudgetStatus.noBudget), isEmpty);
    });

    test('a key that already fired is skipped', () {
      final e = run(
        BudgetStatus.onTrack,
        BudgetStatus.gettingClose,
        fired: {'me:monthly:2026-10-01:warn'},
      );
      expect(e, isEmpty);
    });

    test('the next period resets the dedupe key', () {
      final next = Period.containing(PeriodType.monthly, d('2026-11-02'));
      final e = detectBudgetEvents(
        userId: 'me',
        period: next,
        previous: BudgetStatus.onTrack,
        next: BudgetStatus.gettingClose,
        nextPctBps: 8000,
        firedKeys: {'me:monthly:2026-10-01:warn'},
      );
      expect(e.single.dedupeKey, 'me:monthly:2026-11-01:warn');
    });
  });
}
