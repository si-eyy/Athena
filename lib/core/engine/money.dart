/// Integer-only money and the currency table.
library;

/// A currency. [exponent] is the number of minor-unit digits (PHP 2, JPY 0).
class Currency {
  const Currency({
    required this.code,
    required this.symbol,
    required this.name,
    required this.exponent,
  });

  final String code;
  final String symbol;
  final String name;
  final int exponent;
}

const Currency kPhp = Currency(
  code: 'PHP',
  symbol: '₱',
  name: 'PESO',
  exponent: 2,
);

const Map<String, Currency> kCurrencies = {
  'PHP': kPhp,
  'USD': Currency(code: 'USD', symbol: r'$', name: 'DOLLAR', exponent: 2),
  'EUR': Currency(code: 'EUR', symbol: '€', name: 'EURO', exponent: 2),
  'GBP': Currency(code: 'GBP', symbol: '£', name: 'POUND', exponent: 2),
  'SGD': Currency(code: 'SGD', symbol: r'S$', name: 'DOLLAR', exponent: 2),
  'JPY': Currency(code: 'JPY', symbol: '¥', name: 'YEN', exponent: 0),
  'KRW': Currency(code: 'KRW', symbol: '₩', name: 'WON', exponent: 0),
};

/// Looks up a currency by code. Unknown codes fall back to PHP.
Currency currencyFor(String code) => kCurrencies[code] ?? kPhp;

int _pow10(int e) {
  var r = 1;
  for (var i = 0; i < e; i++) {
    r *= 10;
  }
  return r;
}

/// Groups an integer with thousands separators: 1234567 becomes 1,234,567.
String groupThousands(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// An amount of money stored as an integer count of minor units.
///
/// No double is used anywhere. Changing the display currency never converts
/// the stored amount.
class Money implements Comparable<Money> {
  const Money(this.minor);

  static const Money zero = Money(0);

  final int minor;

  Money operator +(Money other) => Money(minor + other.minor);
  Money operator -(Money other) => Money(minor - other.minor);
  Money operator -() => Money(-minor);
  bool operator <(Money other) => minor < other.minor;
  bool operator <=(Money other) => minor <= other.minor;
  bool operator >(Money other) => minor > other.minor;
  bool operator >=(Money other) => minor >= other.minor;

  bool get isZero => minor == 0;
  bool get isPositive => minor > 0;
  bool get isNegative => minor < 0;

  /// The larger of this and [other].
  Money max(Money other) => minor >= other.minor ? this : other;

  /// The smaller of this and [other].
  Money min(Money other) => minor <= other.minor ? this : other;

  static Money sum(Iterable<Money> values) {
    var total = 0;
    for (final v in values) {
      total += v.minor;
    }
    return Money(total);
  }

  /// Parses a decimal string such as `1234.5` straight to minor units.
  /// Returns null when the text is not a plain non-negative decimal or has
  /// more fraction digits than the currency allows.
  static Money? parse(String input, Currency currency) {
    final m = RegExp(r'^(\d+)(?:\.(\d*))?$').firstMatch(input.trim());
    if (m == null) return null;
    final whole = m.group(1)!;
    final frac = m.group(2) ?? '';
    if (frac.length > currency.exponent) return null;
    final padded = frac.padRight(currency.exponent, '0');
    final v = int.tryParse('$whole$padded');
    return v == null ? null : Money(v);
  }

  /// Formats for display. With [showFraction] false the value is rounded
  /// half-up to whole units (display only, the stored value is unchanged).
  String format(
    Currency currency, {
    bool showFraction = true,
    bool showSymbol = true,
  }) {
    final negative = minor < 0;
    final abs = negative ? -minor : minor;
    final p = _pow10(currency.exponent);
    final withFrac = showFraction && currency.exponent > 0;
    int units;
    var frac = 0;
    if (currency.exponent == 0) {
      units = abs;
    } else if (withFrac) {
      units = abs ~/ p;
      frac = abs % p;
    } else {
      units = (abs + p ~/ 2) ~/ p;
    }
    final b = StringBuffer();
    if (negative && (units != 0 || frac != 0)) b.write('-');
    if (showSymbol) b.write(currency.symbol);
    b.write(groupThousands(units));
    if (withFrac) {
      b.write('.');
      b.write(frac.toString().padLeft(currency.exponent, '0'));
    }
    return b.toString();
  }

  @override
  int compareTo(Money other) => minor.compareTo(other.minor);

  @override
  bool operator ==(Object other) => other is Money && other.minor == minor;

  @override
  int get hashCode => minor.hashCode;

  @override
  String toString() => 'Money($minor)';
}
