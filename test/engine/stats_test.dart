import 'dart:math';

import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Amounts are in minor units: 455 pesos is 45500.
void main() {
  group('frame fixtures (test only, never in app code)', () {
    test('455 of 700 is 65% on track', () {
      final s = periodStats(
        data(
          expenses: [entry('e1', 45500)],
          budgets: [budget('b', 70000, PeriodType.daily)],
        ),
        PeriodType.daily,
        Scope.mine,
      );
      final m = s.members.single;
      expect(m.pctBps, 6500);
      expect(displayPercent(m.pctBps), '65%');
      expect(m.status, BudgetStatus.onTrack);
      expect(m.left, const Money(24500));
      expect(m.over, Money.zero);
    });

    test('880 of 800 is 110% overspending with 80 over', () {
      final s = periodStats(
        data(
          expenses: [entry('e1', 88000)],
          budgets: [budget('b', 80000, PeriodType.daily)],
        ),
        PeriodType.daily,
        Scope.mine,
      );
      final m = s.members.single;
      expect(m.pctBps, 11000);
      expect(m.status, BudgetStatus.overspending);
      expect(m.over, const Money(8000));
      expect(m.left, Money.zero);
      expect(m.fillBps, 10000);
    });

    test('combined 1,335 of 1,500 is 89% with 165 remaining', () {
      final s = periodStats(
        data(
          members: const [
            Member(id: 'me', name: 'Andrea'),
            Member(id: 'p', name: 'Charles'),
          ],
          expenses: [
            entry('e1', 45500, vis: RowVisibility.shared),
            entry('e2', 88000, owner: 'p', vis: RowVisibility.shared),
          ],
          budgets: [
            budget('b1', 70000, PeriodType.daily, vis: RowVisibility.shared),
            budget(
              'b2',
              80000,
              PeriodType.daily,
              owner: 'p',
              vis: RowVisibility.shared,
            ),
          ],
        ),
        PeriodType.daily,
        Scope.ours,
      );
      expect(s.snapshot.planned, const Money(150000));
      expect(s.snapshot.spent, const Money(133500));
      expect(s.snapshot.remaining, const Money(16500));
      expect(s.snapshot.pctBps, 8900);
      expect(s.snapshot.status, BudgetStatus.gettingClose);
      expect(s.worstStatus, BudgetStatus.overspending);
      // Athena speaks to the member with the highest pctBps.
      expect(s.athena.memberId, 'p');
      expect(s.athena.key, 'athena.overspending');
      expect(s.totalSpent, s.snapshot.spent);
    });

    test('3,960 of 5,100 is 78% getting close', () {
      final s = periodStats(
        data(
          expenses: [entry('e1', 396000)],
          budgets: [budget('b', 510000, PeriodType.weekly)],
        ),
        PeriodType.weekly,
        Scope.mine,
      );
      final m = s.members.single;
      expect(m.pctBps, 7765);
      expect(displayPercent(m.pctBps), '78%');
      expect(m.status, BudgetStatus.gettingClose);
      expect(m.left, const Money(114000));
    });

    test('13,600 of 18,000 is 76% on track', () {
      final s = periodStats(
        data(
          expenses: [entry('e1', 1360000)],
          budgets: [budget('b', 1800000, PeriodType.monthly)],
        ),
        PeriodType.monthly,
        Scope.mine,
      );
      final m = s.members.single;
      expect(m.pctBps, 7556);
      expect(displayPercent(m.pctBps), '76%');
      expect(m.status, BudgetStatus.onTrack);
      expect(m.left, const Money(440000));
    });
  });

  group('status boundaries', () {
    BudgetStatus st(int spent, int budget, {int warn = kDefaultWarnBps}) =>
        statusFor(spent: Money(spent), budget: Money(budget), warnBps: warn);

    test('zero budget is noBudget even with spending', () {
      expect(st(0, 0), BudgetStatus.noBudget);
      expect(st(5000, 0), BudgetStatus.noBudget);
    });

    test('just below and at the warning line', () {
      expect(st(7699, 10000), BudgetStatus.onTrack);
      expect(st(7700, 10000), BudgetStatus.gettingClose);
    });

    test('rounding quirk: 76.995% rounds to 77% and is gettingClose', () {
      expect(st(15398, 20000), BudgetStatus.onTrack);
      expect(st(15399, 20000), BudgetStatus.gettingClose);
    });

    test('exactly 100% is gettingClose, any amount over is overspending', () {
      expect(st(10000, 10000), BudgetStatus.gettingClose);
      expect(st(10001, 10000), BudgetStatus.overspending);
    });

    test('one centavo over a huge budget is still overspending', () {
      expect(st(1000000001, 1000000000), BudgetStatus.overspending);
      expect(pctBps(1000000001, 1000000000), 10000);
    });

    test('warn threshold is configurable', () {
      expect(st(5000, 10000, warn: 5000), BudgetStatus.gettingClose);
    });

    test('worst status ignores noBudget when others exist', () {
      expect(worstStatus([]), BudgetStatus.noBudget);
      expect(
        worstStatus([BudgetStatus.noBudget, BudgetStatus.onTrack]),
        BudgetStatus.onTrack,
      );
      expect(
        worstStatus([BudgetStatus.gettingClose, BudgetStatus.overspending]),
        BudgetStatus.overspending,
      );
    });
  });

  group('periodStats details', () {
    test('spending with no budget is noBudget with zero percent', () {
      final s = periodStats(
        data(expenses: [entry('e1', 5000)]),
        PeriodType.daily,
        Scope.mine,
      );
      expect(s.members.single.status, BudgetStatus.noBudget);
      expect(s.members.single.pctBps, 0);
      expect(s.athena.key, 'athena.noBudget');
    });

    test('only rows inside the period count', () {
      final s = periodStats(
        data(
          expenses: [
            entry('in', 1000, date: '2026-10-18'),
            entry('before', 2000, date: '2026-10-17'),
          ],
        ),
        PeriodType.daily,
        Scope.mine,
      );
      expect(s.totalSpent, const Money(1000));
    });

    test('category legend always lists every category and totals 100%', () {
      final s = periodStats(
        data(
          expenses: [
            entry('a', 1000, cat: 'food'),
            entry('b', 1000, cat: 'bills'),
            entry('c', 1000, cat: 'health'),
          ],
        ),
        PeriodType.daily,
        Scope.mine,
      );
      expect(s.categories.length, 7);
      expect(s.categories.fold<int>(0, (a, c) => a + c.shareBps), 10000);
    });

    test('empty data gives zeros and an empty-but-complete legend', () {
      final s = periodStats(data(), PeriodType.monthly, Scope.mine);
      expect(s.totalSpent, Money.zero);
      expect(s.snapshot.pctBps, 0);
      expect(s.snapshot.status, BudgetStatus.noBudget);
      expect(s.categories.length, 7);
      expect(s.categories.every((c) => c.shareBps == 0), isTrue);
      expect(s.members.single.topCategoryId, isNull);
    });

    test('top category: biggest total, ties go to lowest sort order', () {
      final s = periodStats(
        data(
          expenses: [
            entry('a', 1000, cat: 'bills'),
            entry('b', 1000, cat: 'food'),
            entry('c', 500, cat: 'health'),
          ],
        ),
        PeriodType.daily,
        Scope.mine,
      );
      expect(s.members.single.topCategoryId, 'food');
    });

    test('athena tie on pctBps goes to me', () {
      final s = periodStats(
        data(
          members: const [
            Member(id: 'p', name: 'Partner'),
            Member(id: 'me', name: 'Charles'),
          ],
          expenses: [
            entry('a', 5000, vis: RowVisibility.shared),
            entry('b', 5000, owner: 'p', vis: RowVisibility.shared),
          ],
          budgets: [
            budget('b1', 10000, PeriodType.daily, vis: RowVisibility.shared),
            budget(
              'b2',
              10000,
              PeriodType.daily,
              owner: 'p',
              vis: RowVisibility.shared,
            ),
          ],
        ),
        PeriodType.daily,
        Scope.ours,
      );
      expect(s.athena.memberId, 'me');
    });
  });

  group('privacy: scope ours never includes a private row', () {
    test('partner private rows never reach any total', () {
      final s = periodStats(
        data(
          members: const [
            Member(id: 'me', name: 'Charles'),
            Member(id: 'p', name: 'Partner'),
          ],
          expenses: [
            entry('a', 1000, vis: RowVisibility.shared),
            entry('b', 9999, owner: 'p'), // private, must be ignored
            entry('c', 7777), // my own private row, ignored in ours
          ],
        ),
        PeriodType.daily,
        Scope.ours,
      );
      expect(s.totalSpent, const Money(1000));
    });

    test('property: ours total equals the sum of shared rows only', () {
      final rng = Random(7);
      for (var run = 0; run < 500; run++) {
        final rows = <LedgerEntry>[];
        var expected = 0;
        for (var i = 0; i < rng.nextInt(12); i++) {
          final shared = rng.nextBool();
          final owner = rng.nextBool() ? 'me' : 'p';
          final amount = 1 + rng.nextInt(100000);
          rows.add(
            entry(
              'r$i',
              amount,
              owner: owner,
              cat: kCats[rng.nextInt(kCats.length)].id,
              vis: shared ? RowVisibility.shared : RowVisibility.private,
            ),
          );
          if (shared) expected += amount;
        }
        final s = periodStats(
          data(
            members: const [
              Member(id: 'me', name: 'A'),
              Member(id: 'p', name: 'B'),
            ],
            expenses: rows,
          ),
          PeriodType.daily,
          Scope.ours,
        );
        expect(s.totalSpent.minor, expected);
        expect(
          s.categories.fold<int>(0, (a, c) => a + c.amount.minor),
          expected,
        );
      }
    });
  });
}
