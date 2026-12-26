import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The phone's clock. Tests set their own.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today's date. A new day starts a new daily budget, and may end the week or
/// month, so [DayWatcher] checks it while the app is open.
class Today extends Notifier<CalendarDate> {
  @override
  CalendarDate build() => CalendarDate.fromDateTime(ref.watch(clockProvider)());

  void check() {
    final now = CalendarDate.fromDateTime(ref.read(clockProvider)());
    if (now != state) state = now;
  }
}

final todayProvider = NotifierProvider<Today, CalendarDate>(Today.new);

/// Notices a new day: at midnight, and when the app comes back to the front.
class DayWatcher extends ConsumerStatefulWidget {
  const DayWatcher({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<DayWatcher> createState() => _DayWatcherState();
}

class _DayWatcherState extends ConsumerState<DayWatcher> {
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _wait();
  }

  void _check() {
    ref.read(todayProvider.notifier).check();
    _wait();
  }

  void _wait() {
    _midnight?.cancel();
    final now = ref.read(clockProvider)();
    // A second past, so the date has surely changed.
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    _midnight = Timer(next.difference(now), _check);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
