import 'dart:math';

import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test('parses decimal strings straight to minor units', () {
      expect(Money.parse('12.34', kPhp), const Money(1234));
      expect(Money.parse('12.3', kPhp), const Money(1230));
      expect(Money.parse('12.', kPhp), const Money(1200));
      expect(Money.parse('0', kPhp), Money.zero);
    });

    test('rejects too many decimals and junk', () {
      expect(Money.parse('12.345', kPhp), isNull);
      expect(Money.parse('abc', kPhp), isNull);
      expect(Money.parse('-5', kPhp), isNull);
      expect(Money.parse('', kPhp), isNull);
    });

    test('JPY has no minor units', () {
      final jpy = currencyFor('JPY');
      expect(Money.parse('1200', jpy), const Money(1200));
      expect(Money.parse('12.5', jpy), isNull);
      expect(const Money(1200).format(jpy), '¥1,200');
    });

    test('formats with symbol, grouping and sign', () {
      expect(const Money(123456).format(kPhp), '₱1,234.56');
      expect(Money.zero.format(kPhp), '₱0.00');
      expect(const Money(-5).format(kPhp), '-₱0.05');
      expect(const Money(100000000).format(kPhp), '₱1,000,000.00');
    });

    test('whole-unit display rounds half up and never shows -0', () {
      expect(const Money(112000).format(kPhp, showFraction: false), '₱1,120');
      expect(const Money(112050).format(kPhp, showFraction: false), '₱1,121');
      expect(const Money(-30).format(kPhp, showFraction: false), '₱0');
    });

    test('unknown currency code falls back to PHP', () {
      expect(currencyFor('XXX').code, 'PHP');
    });
  });

  group('pctBps and display', () {
    test('rounds half up', () {
      expect(pctBps(1, 3), 3333);
      expect(pctBps(2, 3), 6667);
      expect(pctBps(1, 8), 1250);
      expect(pctBps(1, 16), 625);
    });

    test('zero whole or zero part gives 0', () {
      expect(pctBps(5, 0), 0);
      expect(pctBps(0, 5), 0);
      expect(pctBps(-5, 10), 0);
    });

    test('display percent', () {
      expect(displayPercent(0), '0%');
      expect(displayPercent(6500), '65%');
      expect(displayPercent(7765), '78%');
      expect(displayPercent(7556), '76%');
      expect(displayPercent(10000), '100%');
      expect(displayPercent(50), '0.5%');
      expect(displayPercent(4), '0.1%');
    });
  });

  group('largestRemainderShares', () {
    test('known split', () {
      expect(largestRemainderShares([1, 1, 1]), [3334, 3333, 3333]);
    });

    test('empty and zero input give zero shares', () {
      expect(largestRemainderShares([]), isEmpty);
      expect(largestRemainderShares([0, 0, 0]), [0, 0, 0]);
    });

    test('negative amounts count as zero', () {
      expect(largestRemainderShares([-5, 10]), [0, 10000]);
    });

    test('property: shares always total 10000 or 0', () {
      final rng = Random(42);
      for (var run = 0; run < 2000; run++) {
        final n = rng.nextInt(10);
        final amounts = [
          for (var i = 0; i < n; i++)
            rng.nextBool() ? 0 : rng.nextInt(1000000000),
        ];
        final shares = largestRemainderShares(amounts);
        final sum = shares.fold<int>(0, (a, b) => a + b);
        final total = amounts.fold<int>(0, (a, b) => a + b);
        expect(sum, total > 0 ? 10000 : 0, reason: '$amounts');
        for (final s in shares) {
          expect(s, greaterThanOrEqualTo(0));
        }
      }
    });
  });
}
