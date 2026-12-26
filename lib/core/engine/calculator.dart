/// The Add sheet keypad with + − × ÷, as a pure reducer.
library;

import 'constants.dart';
import 'keypad.dart';
import 'money.dart';

/// Deletes the last character. (Holding it sends [kKeypadClear].)
const String kCalcBackspace = 'backspace';

const String kCalcPlus = '+';
const String kCalcMinus = '−';
const String kCalcTimes = '×';
const String kCalcDivide = '÷';
const List<String> kCalcOps = [kCalcPlus, kCalcMinus, kCalcTimes, kCalcDivide];

/// The longest expression kept, so the field stays readable.
const int kCalcMaxLength = 40;

/// Keypad text such as `0`, `120`, `120+30.5` or `120×`.
class CalcState {
  const CalcState([this.text = '0']);

  /// [amount] as if it had been typed: `120`, or `120.50`.
  factory CalcState.of(Money amount, Currency currency) {
    final unit = BigInt.from(10).pow(currency.exponent).toInt();
    final whole = amount.minor ~/ unit;
    final rest = amount.minor % unit;
    return CalcState(
      rest == 0
          ? '$whole'
          : '$whole.${rest.toString().padLeft(currency.exponent, '0')}',
    );
  }

  final String text;

  static bool isOp(String c) => kCalcOps.contains(c);

  /// Whether there is an operator, so the field shows a sum.
  bool get hasOp => text.split('').any(isOp);

  /// The operator waiting for its second number, as in `120+`.
  String? get pendingOp {
    final last = text[text.length - 1];
    return isOp(last) ? last : null;
  }

  /// The number being typed: the text after the last operator.
  String get current {
    for (var i = text.length - 1; i >= 0; i--) {
      if (isOp(text[i])) return text.substring(i + 1);
    }
    return text;
  }

  /// The result in minor units, rounded half up. Null when it can't be
  /// worked out (dividing by zero) or is too large.
  Money? value(Currency currency) {
    final numbers = <_Q>[];
    final ops = <String>[];
    var buf = StringBuffer();
    for (final ch in text.split('')) {
      if (isOp(ch)) {
        numbers.add(_Q.parse(buf.toString()));
        ops.add(ch);
        buf = StringBuffer();
      } else {
        buf.write(ch);
      }
    }
    if (buf.isEmpty) {
      // A trailing operator waits for its number; ignore it.
      if (ops.isNotEmpty) ops.removeLast();
    } else {
      numbers.add(_Q.parse(buf.toString()));
    }
    if (numbers.isEmpty) return Money.zero;

    // × and ÷ first, then + and − from left to right.
    final terms = <_Q>[numbers.first];
    final signs = <String>[];
    for (var i = 0; i < ops.length; i++) {
      final op = ops[i];
      final n = numbers[i + 1];
      if (op == kCalcTimes) {
        terms.last = terms.last * n;
      } else if (op == kCalcDivide) {
        if (n.isZero) return null;
        terms.last = terms.last / n;
      } else {
        terms.add(n);
        signs.add(op);
      }
    }
    var total = terms.first;
    for (var i = 0; i < signs.length; i++) {
      total = signs[i] == kCalcPlus
          ? total + terms[i + 1]
          : total - terms[i + 1];
    }
    final minor = total.roundTo(currency.exponent);
    final limit = BigInt.from(10).pow(kMaxIntegerDigits + currency.exponent);
    if (minor.abs() >= limit) return null;
    return Money(minor.toInt());
  }

  /// The amount to save: the result when it is above zero, else zero.
  Money amount(Currency currency) {
    final v = value(currency);
    return v != null && v.isPositive ? v : Money.zero;
  }

  /// `₱680.00` for one number, or `₱1,200 + 30.5` for a sum.
  String display(Currency currency) {
    if (!hasOp) return KeypadState(text).display(currency);
    final b = StringBuffer(currency.symbol);
    var number = StringBuffer();
    void flush() {
      final s = number.toString();
      if (s.isEmpty) return;
      final parts = s.split('.');
      b.write(groupThousands(int.tryParse(parts[0]) ?? 0));
      if (parts.length > 1) b.write('.${parts[1]}');
      number = StringBuffer();
    }

    for (final ch in text.split('')) {
      if (isOp(ch)) {
        flush();
        b.write(' $ch ');
      } else {
        number.write(ch);
      }
    }
    flush();
    return b.toString().trimRight();
  }
}

/// Applies one key: `0`-`9`, `.`, an operator, [kCalcBackspace] or
/// [kKeypadClear]. Each number follows the plain keypad's rules: one
/// decimal point, at most the currency's decimals, at most 9 digits before
/// the point, and leading zeros collapse.
CalcState calcReduce(CalcState state, String key, Currency currency) {
  final text = state.text;
  if (key == kKeypadClear) return const CalcState();

  if (key == kCalcBackspace) {
    final t = text.substring(0, text.length - 1);
    return CalcState(t.isEmpty ? '0' : t);
  }

  if (text.length >= kCalcMaxLength) return state;

  if (CalcState.isOp(key)) {
    final pending = state.pendingOp;
    if (pending != null) {
      return CalcState('${text.substring(0, text.length - 1)}$key');
    }
    final trimmed = text.endsWith('.')
        ? text.substring(0, text.length - 1)
        : text;
    return CalcState('$trimmed$key');
  }

  final cur = state.current;
  if (key == kKeypadDot) {
    if (currency.exponent == 0 || cur.contains('.')) return state;
    return CalcState(cur.isEmpty ? '${text}0.' : '$text.');
  }

  if (key.length != 1 || key.codeUnitAt(0) < 48 || key.codeUnitAt(0) > 57) {
    return state;
  }
  final dot = cur.indexOf('.');
  if (dot >= 0) {
    if (cur.length - dot - 1 >= currency.exponent) return state;
    return CalcState('$text$key');
  }
  if (cur == '0') return CalcState('${text.substring(0, text.length - 1)}$key');
  if (cur.length >= kMaxIntegerDigits) return state;
  return CalcState('$text$key');
}

/// An exact fraction, so 0.1 + 0.2 is 0.3 and 10 ÷ 3 rounds once.
class _Q {
  _Q(BigInt n, BigInt d) : n = d.isNegative ? -n : n, d = d.abs();

  factory _Q.parse(String s) {
    final t = s.endsWith('.') ? s.substring(0, s.length - 1) : s;
    if (t.isEmpty) return _Q(BigInt.zero, BigInt.one);
    final parts = t.split('.');
    final frac = parts.length > 1 ? parts[1] : '';
    return _Q(
      BigInt.parse('${parts[0]}$frac'),
      BigInt.from(10).pow(frac.length),
    );
  }

  final BigInt n;
  final BigInt d;

  bool get isZero => n == BigInt.zero;

  _Q operator +(_Q o) => _Q(n * o.d + o.n * d, d * o.d);
  _Q operator -(_Q o) => _Q(n * o.d - o.n * d, d * o.d);
  _Q operator *(_Q o) => _Q(n * o.n, d * o.d);
  _Q operator /(_Q o) => _Q(n * o.d, d * o.n);

  /// To an integer count of 10^-[exponent] units, halves away from zero.
  BigInt roundTo(int exponent) {
    final scaled = n * BigInt.from(10).pow(exponent);
    final q = (scaled.abs() * BigInt.two + d) ~/ (d * BigInt.two);
    return scaled.isNegative ? -q : q;
  }
}
