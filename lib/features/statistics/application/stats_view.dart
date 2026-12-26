import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Statistics is showing: a day, and how much around it.
class StatsViewState {
  const StatsViewState({this.tab = 0, this.day, this.opened = 0});

  /// 0 Daily, 1 Weekly, 2 Monthly.
  final int tab;

  /// The chosen day. Null follows today, also after midnight.
  final CalendarDate? day;

  /// Goes up each time another page opens Statistics on a day, so that the
  /// page can go back to its top.
  final int opened;
}

class StatsView extends Notifier<StatsViewState> {
  @override
  StatsViewState build() {
    // Someone else signing in starts on today again.
    ref.watch(currentUserIdProvider);
    return const StatsViewState();
  }

  void showTab(int tab) =>
      state = StatsViewState(tab: tab, day: state.day, opened: state.opened);

  void showDay(CalendarDate? day) =>
      state = StatsViewState(tab: state.tab, day: day, opened: state.opened);

  /// From the calendar on Home: that one day, from the top.
  void open(CalendarDate? day) =>
      state = StatsViewState(day: day, opened: state.opened + 1);
}

final statsViewProvider = NotifierProvider<StatsView, StatsViewState>(
  StatsView.new,
);
