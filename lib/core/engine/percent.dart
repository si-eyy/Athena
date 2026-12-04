/// Basis-point percentages and category shares.
library;

import 'constants.dart';

/// Percentage of [part] in [whole] as integer basis points, rounded half-up.
/// Returns 0 when [whole] or [part] is not positive.
int pctBps(int part, int whole) {
  if (whole <= 0 || part <= 0) return 0;
  return (part * kBpsFull + whole ~/ 2) ~/ whole;
}

/// Display text for a basis-point value. Whole percent normally. Above 0 and
/// below 1 percent it shows one decimal, never lower than 0.1%.
String displayPercent(int bps) {
  if (bps <= 0) return '0%';
  if (bps < 100) {
    var tenths = (bps + 5) ~/ 10;
    if (tenths < 1) tenths = 1;
    return '${tenths ~/ 10}.${tenths % 10}%';
  }
  return '${(bps + 50) ~/ 100}%';
}

/// Category shares by the largest remainder method.
///
/// The result always sums to exactly 10000 bps, or to 0 when nothing was
/// spent. Ties go to the lowest index. Negative amounts count as 0.
List<int> largestRemainderShares(List<int> amounts) {
  final n = amounts.length;
  final clean = [for (final a in amounts) a > 0 ? a : 0];
  var total = 0;
  for (final a in clean) {
    total += a;
  }
  if (total <= 0) return List<int>.filled(n, 0);

  final shares = List<int>.filled(n, 0);
  final remainders = List<int>.filled(n, 0);
  var assigned = 0;
  for (var i = 0; i < n; i++) {
    final scaled = clean[i] * kBpsFull;
    shares[i] = scaled ~/ total;
    remainders[i] = scaled % total;
    assigned += shares[i];
  }
  final order = List<int>.generate(n, (i) => i)
    ..sort((a, b) {
      final byRem = remainders[b].compareTo(remainders[a]);
      return byRem != 0 ? byRem : a.compareTo(b);
    });
  var left = kBpsFull - assigned;
  for (final i in order) {
    if (left <= 0) break;
    shares[i] += 1;
    left -= 1;
  }
  return shares;
}
