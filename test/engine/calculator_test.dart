import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

CalcState press(String keys, {Currency currency = kPhp}) {
  var s = const CalcState();
  for (final k in keys.split(' ')) {
    s = calcReduce(s, k, currency);
  }
  return s;
}

void main() {
  test('one number behaves like the plain keypad', () {
    final s = press('1 2 . 5');
    expect(s.text, '12.5');
    expect(s.display(kPhp), '₱12.50');
    expect(s.amount(kPhp), const Money(1250));
    expect(s.hasOp, isFalse);
  });

  test('adds, subtracts, then × and ÷ before + and −', () {
    expect(press('1 2 0 + 3 0').amount(kPhp), const Money(15000));
    expect(press('1 0 0 − 2 5 . 5').amount(kPhp), const Money(7450));
    expect(press('2 + 3 × 4').amount(kPhp), const Money(1400));
    expect(press('1 0 ÷ 4').amount(kPhp), const Money(250));
  });

  test('works exactly, then rounds once', () {
    expect(press('0 . 1 + 0 . 2').amount(kPhp), const Money(30));
    expect(press('1 0 ÷ 3').amount(kPhp), const Money(333));
    expect(press('2 0 ÷ 3').amount(kPhp), const Money(667));
    expect(press('1 9 . 9 9 × 3').amount(kPhp), const Money(5997));
  });

  test('a trailing operator waits and can be swapped', () {
    final s = press('5 0 + ×');
    expect(s.text, '50×');
    expect(s.pendingOp, kCalcTimes);
    expect(s.amount(kPhp), const Money(5000));
    expect(s.display(kPhp), '₱50 ×');
  });

  test('shows the sum as typed', () {
    expect(press('1 2 0 0 + 3 0 . 5').display(kPhp), '₱1,200 + 30.5');
    expect(press('5 + .').text, '5+0.');
  });

  test('dividing by zero or going below zero saves nothing', () {
    expect(press('5 ÷ 0').value(kPhp), isNull);
    expect(press('5 ÷ 0').amount(kPhp), Money.zero);
    expect(press('5 − 9').amount(kPhp), Money.zero);
  });

  test('backspace deletes one character; clear resets', () {
    expect(press('1 2 + backspace').text, '12');
    expect(press('7 backspace').text, '0');
    expect(press('1 2 + 3 AC').text, '0');
  });

  test('each number keeps the digit and decimal limits', () {
    expect(press('1 . 2 3 4').text, '1.23');
    expect(press('1 . 2 .').text, '1.2');
    expect(press('0 0 7').text, '7');
    expect(press('5 + 0 0 7').text, '5+7');
    expect(press('1 2 3 4 5 6 7 8 9 0').text, '123456789');
    expect(press('1 . 5', currency: currencyFor('JPY')).text, '15');
  });

  test('too large a result is refused', () {
    expect(press('9 9 9 9 9 9 9 9 9 × 9 9 9').value(kPhp), isNull);
  });
}
