import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Period p(PeriodType t, String anchor) => Period.containing(t, d(anchor));

void main() {
  group('Period', () {
    test('week is Monday to Sunday', () {
      final w = p(PeriodType.weekly, '2026-10-18'); // a Sunday
      expect(w.start, d('2026-10-12'));
      expect(w.endInclusive, d('2026-10-18'));
      expect(w.daysInPeriod, 7);
    });

    test('week can cross a month boundary', () {
      final w = p(PeriodType.weekly, '2026-09-30');
      expect(w.start, d('2026-09-28'));
      expect(w.endInclusive, d('2026-10-04'));
    });

    test('week start is a setting', () {
      final w = Period.containing(
        PeriodType.weekly,
        d('2026-10-18'),
        weekStartsOn: DateTime.sunday,
      );
      expect(w.start, d('2026-10-18'));
      expect(w.endInclusive, d('2026-10-24'));
    });

    test('month end and leap February', () {
      expect(p(PeriodType.monthly, '2026-12-31').daysInPeriod, 31);
      expect(p(PeriodType.monthly, '2028-02-10').daysInPeriod, 29);
      expect(p(PeriodType.monthly, '2026-02-10').daysInPeriod, 28);
      expect(p(PeriodType.monthly, '2100-02-10').daysInPeriod, 28);
    });

    test('contains is inclusive at both ends', () {
      final w = p(PeriodType.weekly, '2026-10-14');
      expect(w.contains(d('2026-10-12')), isTrue);
      expect(w.contains(d('2026-10-18')), isTrue);
      expect(w.contains(d('2026-10-11')), isFalse);
      expect(w.contains(d('2026-10-19')), isFalse);
    });
  });

  group('resolveBudget', () {
    Money resolve(
      PeriodType t,
      List<Budget> budgets, {
      String anchor = '2026-10-18',
      Scope scope = Scope.mine,
    }) => resolveBudget(
      period: p(t, anchor),
      ownerId: 'me',
      budgets: budgets,
      scope: scope,
    );

    test('direct budget of the same type wins', () {
      final b = [
        budget('1', 50000, PeriodType.daily),
        budget('2', 999999, PeriodType.monthly),
      ];
      expect(resolve(PeriodType.daily, b), const Money(50000));
    });

    test('overall budget beats category budgets', () {
      final b = [
        budget('1', 100000, PeriodType.monthly),
        budget('2', 30000, PeriodType.monthly, cat: 'food'),
      ];
      expect(resolve(PeriodType.monthly, b), const Money(100000));
    });

    test('category budgets are summed when there is no overall one', () {
      final b = [
        budget('1', 30000, PeriodType.monthly, cat: 'food'),
        budget('2', 20000, PeriodType.monthly, cat: 'bills'),
      ];
      expect(resolve(PeriodType.monthly, b), const Money(50000));
    });

    test('derives from monthly using days in month', () {
      final b = [budget('1', 310000, PeriodType.monthly)];
      expect(resolve(PeriodType.daily, b), const Money(10000)); // 31 days
      expect(resolve(PeriodType.weekly, b), const Money(70000));
    });

    test('derivation uses the right month length', () {
      final b = [budget('1', 10000, PeriodType.monthly)];
      expect(
        resolve(PeriodType.daily, b, anchor: '2026-02-10'),
        const Money(357),
      ); // 28 days
      expect(
        resolve(PeriodType.weekly, b, anchor: '2026-02-10'),
        const Money(2500),
      );
    });

    test('rounds half up', () {
      final b = [budget('1', 14, PeriodType.monthly)];
      expect(
        resolve(PeriodType.daily, b, anchor: '2026-02-10'),
        const Money(1),
      ); // 14 / 28 = 0.5
    });

    test('derives from weekly and daily when no monthly exists', () {
      final weekly = [budget('1', 7000, PeriodType.weekly)];
      expect(resolve(PeriodType.daily, weekly), const Money(1000));
      expect(resolve(PeriodType.monthly, weekly), const Money(31000));
      final daily = [budget('1', 1000, PeriodType.daily)];
      expect(resolve(PeriodType.weekly, daily), const Money(7000));
      expect(resolve(PeriodType.monthly, daily), const Money(31000));
    });

    test('monthly source is tried before weekly and daily', () {
      final b = [
        budget('1', 310000, PeriodType.monthly),
        budget('2', 7000, PeriodType.weekly),
      ];
      expect(resolve(PeriodType.daily, b), const Money(10000));
    });

    test('no budgets gives zero', () {
      expect(resolve(PeriodType.monthly, []), Money.zero);
    });

    test('scope ours ignores private budgets', () {
      final b = [
        budget('1', 50000, PeriodType.daily),
        budget(
          '2',
          20000,
          PeriodType.daily,
          vis: RowVisibility.shared,
          cat: 'food',
        ),
      ];
      expect(
        resolve(PeriodType.daily, b, scope: Scope.ours),
        const Money(20000),
      );
      expect(resolve(PeriodType.daily, b), const Money(50000));
    });
  });
}
