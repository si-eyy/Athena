import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/transactions/application/today.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;

  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(() => now)],
        child: const DayWatcher(child: SizedBox()),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(SizedBox)));
  }

  testWidgets('an open app moves to the new day at midnight', (tester) async {
    now = DateTime(2026, 12, 31, 23, 50);
    final c = await pump(tester);
    expect(c.read(todayProvider), const CalendarDate(2026, 12, 31));

    now = DateTime(2027, 1, 1, 0, 0, 1);
    await tester.pump(const Duration(minutes: 10, seconds: 1));
    expect(c.read(todayProvider), const CalendarDate(2027, 1, 1));

    // And again the night after.
    now = DateTime(2027, 1, 2, 0, 0, 1);
    await tester.pump(const Duration(days: 1));
    expect(c.read(todayProvider), const CalendarDate(2027, 1, 2));
  });

  testWidgets('coming back to the app on another day', (tester) async {
    now = DateTime(2026, 12, 26, 20);
    final c = await pump(tester);
    expect(c.read(todayProvider), const CalendarDate(2026, 12, 26));

    now = DateTime(2026, 12, 28, 7);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(c.read(todayProvider), const CalendarDate(2026, 12, 28));
  });
}
