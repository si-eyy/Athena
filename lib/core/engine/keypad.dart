/// The Add sheet keypad as a pure reducer.
library;

import 'constants.dart';
import 'money.dart';

const String kKeypadClear = 'AC';
const String kKeypadDot = '.';

/// Keypad text such as `0`, `12`, `12.`, or `12.5`.
class KeypadState {
  const KeypadState([this.text = '0']);
  final String text;

  /// The typed amount in minor units. Zero when nothing valid is typed.
  Money amount(Currency currency) => Money.parse(text, currency) ?? Money.zero;

  /// Display text such as `₱680.00`, padded to the currency's decimals.
  String display(Currency currency) {
    final parts = text.split('.');
    final whole = groupThousands(int.tryParse(parts[0]) ?? 0);
    final frac = parts.length > 1 ? parts[1] : '';
    final b = StringBuffer(currency.symbol)..write(whole);
    if (currency.exponent > 0) {
      b
        ..write('.')
        ..write(frac.padRight(currency.exponent, '0'));
    }
    return b.toString();
  }
}

/// Applies one key press. Keys are `0` to `9`, `.`, and `AC`.
///
/// Digits append, there is one decimal point, at most the currency's
/// decimals, at most 9 digits before the point, leading zeros collapse, and
/// AC resets to 0.
KeypadState keypadReduce(KeypadState state, String key, Currency currency) {
  final text = state.text;
  if (key == kKeypadClear) return const KeypadState();

  if (key == kKeypadDot) {
    if (currency.exponent == 0 || text.contains('.')) return state;
    return KeypadState('$text.');
  }

  if (key.length != 1 || key.codeUnitAt(0) < 48 || key.codeUnitAt(0) > 57) {
    return state;
  }

  final dot = text.indexOf('.');
  if (dot >= 0) {
    final decimals = text.length - dot - 1;
    if (decimals >= currency.exponent) return state;
    return KeypadState('$text$key');
  }
  if (text == '0') return KeypadState(key);
  if (text.length >= kMaxIntegerDigits) return state;
  return KeypadState('$text$key');
}
