import 'dart:async';
import 'dart:math' as math;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/tour/application/tour_controller.dart';
import 'package:athena/features/tour/application/tour_stops.dart';
import 'package:athena/features/tour/presentation/tour_demos.dart';
import 'package:athena/features/tour/presentation/tour_guide.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_snack.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Runs Athena's tour over the four tabs: opens the right tab, scrolls to
/// each stop, and shows her beside it. Nothing at all while there is no tour.
class TourLayer extends ConsumerStatefulWidget {
  const TourLayer({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<TourLayer> createState() => _TourLayerState();
}

class _TourLayerState extends ConsumerState<TourLayer>
    with TickerProviderStateMixin {
  late final AnimationController _blur = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 220),
  );

  /// Moves the sharp part from the last stop to this one.
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
    value: 1,
  );

  final _bubble = GlobalKey();

  /// How tall the bubble is, measured after each frame.
  double _bubbleHeight = 130;

  /// The stop on screen; kept while the tour fades out.
  TourState? _tour;
  TourTarget? _from;
  TourTarget? _to;

  /// The page being scrolled to this stop, and where it will stop.
  ScrollPosition? _scrolling;
  double _scrollEnd = 0;

  /// The page has arrived, so Athena may speak.
  bool _ready = false;

  /// A real sheet or the chat is open: Athena waits.
  bool _away = false;

  /// Bumped at every stop, so a late scroll never shows an old one.
  int _visit = 0;
  bool _tracking = false;

  @override
  void initState() {
    super.initState();
    _blur.addStatusListener((status) {
      if (status.isDismissed && mounted) setState(() => _tour = null);
    });
    _tour = ref.read(tourProvider);
    if (_tour != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tour != null) _visitStop();
      });
    }
  }

  @override
  void dispose() {
    _blur.dispose();
    _glide.dispose();
    super.dispose();
  }

  void _onTour(TourState? before, TourState? now) {
    if (now == null) {
      _visit++;
      setState(() {
        _ready = false;
        // Ended before it could begin: there is nothing to fade out.
        if (_blur.isDismissed) _tour = null;
      });
      Motion.reduced(context) ? _blur.value = 0 : _blur.reverse();
    } else if (before?.index != now.index) {
      _from = _sharp;
      _tour = now;
      _visitStop();
    }
  }

  void _visitStop() {
    final visit = ++_visit;
    setState(() {
      _ready = false;
      _to = null;
      _scrolling = null;
      _glide.value = 0;
    });
    Motion.reduced(context) ? _blur.value = 1 : _blur.forward();
    final tab = _tour!.stop.tab;
    if (tab != null && widget.shell.currentIndex != tab) {
      widget.shell.goBranch(tab);
    }
    _track();
    _arrive(visit, 40);
  }

  /// Waits for the page to be there (a tab is built when first opened), then
  /// goes to the stop. After [tries] frames Athena speaks without it.
  void _arrive(int visit, int tries) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) async {
        if (!mounted || visit != _visit) return;
        _measure();
        final spot = _tour!.stop.spot;
        final target = spot == null ? null : TourMark.find(spot);
        if (spot != null && target == null && tries > 0) {
          _arrive(visit, tries - 1);
          return;
        }
        final still = Motion.reduced(context);
        if (spot != null && target != null) {
          _scrollTo(spot, target, still);
        } else if (_tour!.isLast) {
          _scrollHome(still);
        }
        setState(() => _to = spot == null ? null : _landing(spot));
        if (still) {
          _glide.value = 1;
        } else {
          await _glide.forward(from: 0);
        }
        if (!mounted || visit != _visit) return;
        _scrolling = null;
        // Once more: the cards may have grown while the page came in.
        final landed = spot == null ? null : TourMark.find(spot);
        if (landed != null) _scrollTo(spot!, landed, still);
        setState(() => _ready = true);
      })
      ..scheduleFrame();
  }

  double get _guideHeight => TourSpec.heightFor(context, _bubbleHeight);

  /// Not to be called while building: sizes are only known after a frame.
  bool _measure() {
    final height = _bubble.currentContext?.size?.height;
    if (height == null || (height - _bubbleHeight).abs() < 0.5) return false;
    _bubbleHeight = height;
    return true;
  }

  /// Room for the sharp part and Athena, clear of the clock and the home bar.
  (double, double) get _view {
    final media = MediaQuery.of(context);
    return (
      media.padding.top + 8,
      media.size.height - math.max(media.padding.bottom, 8),
    );
  }

  /// Brings [spot] where Athena fits under it, or else above it.
  void _scrollTo(TourSpot spot, TourTarget target, bool still) {
    final scroll = TourMark.scrollOf(spot);
    if (scroll == null || !scroll.hasContentDimensions) return;
    if (_tour!.stop.inside) {
      // The round buttons are all at the top of their page.
      _scroll(scroll, 0, still);
      return;
    }
    final (top, bottom) = _view;
    final bar = TourMark.find(TourSpot.profileTab)?.rect.top ?? bottom;
    final guide = _guideHeight + TourSpec.gap + 4;
    final at = target.rect.top;
    final height = math.min(target.rect.height, _room);

    // Where the top of it may be, with Athena under it and with her above.
    final under = (top, bottom - guide - height);
    final above = (top + guide, bar - 6 - height);
    bool holds((double, double) range) => at >= range.$1 && at <= range.$2;
    if (holds(under) || holds(above)) return;

    // How far down and up the page can bring it.
    final low = at + scroll.pixels - scroll.maxScrollExtent;
    final high = at + scroll.pixels - scroll.minScrollExtent;
    double? within((double, double) range) {
      final from = math.max(range.$1, low);
      final to = math.min(range.$2, high);
      return from > to ? null : (from + to) / 2;
    }

    final goal = within(under) ?? within(above) ?? top;
    _scroll(scroll, scroll.pixels + at - goal, still);
  }

  /// Where [spot] is once its page has stopped scrolling, so the sharp part
  /// glides straight there.
  TourTarget? _landing(TourSpot spot) {
    final now = TourMark.find(spot);
    final page = _scrolling;
    if (now == null || page == null) return now;
    return TourTarget(
      now.rect.translate(0, page.pixels - _scrollEnd),
      now.radius,
    );
  }

  /// The tour ends where the app begins: at the top of Home.
  void _scrollHome(bool still) {
    final scroll = TourMark.scrollOf(TourSpot.balance);
    if (scroll != null && scroll.hasContentDimensions) {
      _scroll(scroll, 0, still);
    }
  }

  void _scroll(ScrollPosition scroll, double offset, bool still) {
    final to = offset.clamp(scroll.minScrollExtent, scroll.maxScrollExtent);
    if ((to - scroll.pixels).abs() < 1) return;
    if (still) {
      scroll.jumpTo(to);
    } else {
      if (!_glide.isCompleted) {
        _scrolling = scroll;
        _scrollEnd = to;
      }
      unawaited(
        scroll.animateTo(
          to,
          duration: _glide.duration! * 0.9,
          curve: Curves.easeInOutCubic,
        ),
      );
    }
  }

  /// Follows the stop while its page scrolls or its cards load.
  void _track() {
    if (_tracking) return;
    _tracking = true;
    void look(Duration _) {
      if (!mounted || _tour == null) {
        _tracking = false;
        return;
      }
      final spot = _tour!.stop.spot;
      final resized = _measure();
      final now = _to == null || spot == null ? null : _landing(spot);
      final moved = now != null && !now.near(_to);
      if (resized || moved) setState(() => _to = now ?? _to);
      WidgetsBinding.instance.addPostFrameCallback(look);
    }

    WidgetsBinding.instance.addPostFrameCallback(look);
  }

  /// What is sharp right now, on its way from the last stop.
  TourTarget? get _sharp {
    if (_away || _tour == null) return null;
    final to = _to == null ? null : _framed(_to!);
    final from = _from;
    final t = Curves.easeInOutCubic.transform(_glide.value);
    if (to == null && (from == null || t == 1)) return null;
    TourTarget dot(TourTarget at) => TourTarget(
      Rect.fromCenter(center: at.rect.center, width: 0, height: 0),
      0,
    );
    return TourTarget.lerp(from ?? dot(to!), to ?? dot(from!), t);
  }

  /// The tallest a card can be with Athena still beside it.
  double get _room {
    final (top, bottom) = _view;
    return math.max(90, bottom - top - _guideHeight - 2 * TourSpec.gap);
  }

  /// With a little air around it. A card too tall to fit beside Athena shows
  /// its top part only.
  TourTarget _framed(TourTarget target) {
    if (_tour!.stop.inside) return target.inflate(5);
    final framed = target.inflate(4);
    final rect = framed.rect;
    var height = math.min(rect.height, _room);
    if (_glide.isCompleted) {
      // The page could not bring it to a better place.
      final (top, bottom) = _view;
      final guide = _guideHeight + TourSpec.gap;
      final under = bottom - guide - rect.top;
      if (height > under && rect.top - guide < top) {
        height = math.max(90, under);
      }
    }
    return TourTarget(
      Rect.fromLTWH(rect.left, rect.top, rect.width, height),
      framed.radius,
    );
  }

  TourController get _controller => ref.read(tourProvider.notifier);

  int get _entries {
    final data = ref.read(engineDataProvider);
    return data.income.length + data.expenses.length + data.budgets.length;
  }

  /// Opens the real thing, then goes on when it closes.
  Future<void> _open(Future<void> Function() page) async {
    final visit = _visit;
    final before = _entries;
    setState(() {
      _away = true;
      _ready = false;
    });
    await page();
    if (!mounted) return;
    setState(() => _away = false);
    if (visit == _visit) _controller.next(added: _entries > before);
  }

  void _tapTarget() {
    switch (_tour!.stop.action) {
      case TourAction.next || TourAction.openProfile:
        _controller.next();
      case TourAction.add:
        unawaited(_open(() => showAddEntrySheet(context)));
      case TourAction.partner:
        unawaited(_open(() => showPartnerSheet(context)));
      case TourAction.chat:
        unawaited(_open(() => context.push(AppRoutes.athena)));
    }
  }

  void _skip() {
    _controller.end();
    showAthenaSnack(
      context,
      aboveNav: true,
      notice: AthenaNotice.hello,
      text: AppStrings.tourSkipped,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TourState?>(tourProvider, _onTour);
    final tour = _tour;
    return PopScope(
      canPop: ref.watch(tourProvider) == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !_ready) return;
        tour?.isFirst ?? true ? _controller.end() : _controller.back();
      },
      child: tour == null ? const SizedBox.shrink() : _guide(tour),
    );
  }

  Widget _guide(TourState tour) {
    final stop = tour.stop;
    final hasPartner = ref.watch(householdProvider).value?.hasPartner ?? false;
    final facts = TourFacts(
      name: ref.watch(myProfileProvider).value?.displayName.trim() ?? '',
      hasPartner: hasPartner,
      hasMoney: ref.watch(engineDataProvider).income.isNotEmpty,
      added: tour.added,
    );
    final numbered = [
      for (final s in tourStops)
        if (s != tourStops.last && !(hasPartner && s.soloOnly)) s,
    ];
    final byButton = stop.action != TourAction.next;

    // Nothing under it can be tapped, or read by VoiceOver.
    return BlockSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: Listenable.merge([_blur, _glide]),
          builder: (context, _) => TourGuide(
            message: stop.say(facts),
            art: stop.art,
            part: tour.isLast ? null : stop.part.label,
            step: tour.isLast
                ? null
                : AppStrings.tourStep(
                    numbered.indexOf(stop) + 1,
                    numbered.length,
                  ),
            target: _sharp,
            targetLabel: switch (stop.action) {
              TourAction.next => null,
              TourAction.add => AppStrings.addEntry,
              TourAction.openProfile => AppStrings.navProfile,
              TourAction.partner => AppStrings.yourPartner,
              TourAction.chat => AppStrings.askAthena,
            },
            inside: stop.inside,
            demo: switch (stop.demo) {
              TourDemo.invite => const InviteDemo(),
              TourDemo.sharing => const SharingDemo(),
              null => null,
            },
            nextLabel: tour.isLast
                ? AppStrings.startBudgeting
                : byButton && stop.action != TourAction.openProfile
                ? AppStrings.tourLater
                : AppStrings.next,
            quietNext: byButton,
            // On a card, a tap anywhere goes on, like the welcome pages. On
            // a button it has to be the button.
            onTarget: stop.spot == null ? null : _tapTarget,
            onOutside: byButton || tour.isLast ? null : _controller.next,
            onSkip: tour.isLast ? null : _skip,
            onBack: tour.isFirst || tour.isLast ? null : _controller.back,
            onNext: tour.isLast ? _controller.end : _controller.next,
            blur: _blur.value,
            ready: _ready && !_away,
            bubbleKey: _bubble,
          ),
        ),
      ),
    );
  }
}
