import 'package:athena/core/router/session.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/tour/application/tour_stops.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where Athena's tour is. [index] counts in [tourStops].
@immutable
class TourState {
  const TourState(this.index, {this.added = false});

  final int index;

  /// Something was added with + on the way.
  final bool added;

  TourStop get stop => tourStops[index];
  bool get isFirst => index == 0;
  bool get isLast => index == tourStops.length - 1;
}

/// Athena's tour of the app; null while it is not on. It starts by itself
/// once, when onboarding is done, and again from Profile whenever wanted.
class TourController extends Notifier<TourState?> {
  @override
  TourState? build() {
    // Signing out ends it.
    ref.listen(sessionProvider, (_, now) {
      if (now != AppSession.ready) state = null;
    });
    return null;
  }

  void start() => state = const TourState(0);

  void end() => state = null;

  void next({bool added = false}) => _move(1, added: added);

  void back() => _move(-1);

  void _move(int by, {bool added = false}) {
    final now = state;
    if (now == null) return;
    final hasPartner = ref.read(householdProvider).value?.hasPartner ?? false;
    var i = now.index + by;
    while (i > 0 &&
        i < tourStops.length &&
        hasPartner &&
        tourStops[i].soloOnly) {
      i += by;
    }
    if (i < 0) return;
    state = i >= tourStops.length
        ? null
        : TourState(i, added: now.added || added);
  }
}

final tourProvider = NotifierProvider<TourController, TourState?>(
  TourController.new,
);
