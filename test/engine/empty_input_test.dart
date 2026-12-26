import 'package:athena/core/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('no function throws or returns bad values on empty input', () {
    for (final scope in Scope.values) {
      for (final type in PeriodType.values) {
        final s = periodStats(data(), type, scope);
        expect(s.totalSpent, Money.zero);
        expect(s.members, isNotEmpty);
      }
      final h = homeSummary(data(), scope);
      expect(h.savings.total, Money.zero);
    }
    expect(largestRemainderShares([]), isEmpty);
    expect(pctBps(0, 0), 0);
    expect(worstStatus([]), BudgetStatus.noBudget);
  });

  test('empty data with no members still yields the current user', () {
    final s = periodStats(
      data(members: const []),
      PeriodType.daily,
      Scope.ours,
    );
    expect(s.members.single.memberId, 'me');
  });
}
