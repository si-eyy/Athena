import 'dart:math' as math;

import 'package:athena/core/athena/athena_copy.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/statistics/application/stats_view.dart';
import 'package:athena/features/statistics/presentation/statistics_notice.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/features/statistics/presentation/stats_days.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/application/page_status.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_notification.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:athena/shared/widgets/top_bar_tint.dart';
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Statistics, built to the Figma frames "Statistics Daily Solo" (155:577)
/// and "Statistics Daily Shared" (155:411): a calendar to pick the day,
/// that day, week or month's spending by category against
/// the period budget, each person's budget, the combined snapshot and a
/// status notice pinned above the bottom bar. Laid out on the 390 px frame and scaled like Home.
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  static const double frameWidth = 390;

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  static const _types = [
    PeriodType.daily,
    PeriodType.weekly,
    PeriodType.monthly,
  ];
  static const _titles = [
    AppStrings.dailySpending,
    AppStrings.weeklySpending,
    AppStrings.monthlySpendingTitle,
  ];
  static const _periodWords = ['daily', 'weekly', 'monthly'];

  final _page = ScrollController();

  /// The notice last closed for each period. It stays away until Athena has
  /// something new to say.
  final _closed = <int, StatsNoticeData>{};
  double _noticeHeight = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(statsViewProvider);
    final index = view.tab;
    // Opened on a day from Home: that day's figures are at the top.
    ref.listen(statsViewProvider.select((v) => v.opened), (_, _) {
      if (_page.hasClients) _page.jumpTo(0);
    });
    final currency = ref.watch(myCurrencyProvider);
    final data = ref.watch(engineDataProvider);
    final today = data.anchor;
    final day = view.day ?? today;
    final scope = ref.watch(effectiveScopeProvider);
    final household = ref.watch(householdProvider).value;
    final hasPartner = household?.hasPartner ?? false;
    final names = ref.watch(categoryNamesProvider);
    final profileName =
        ref.watch(myProfileProvider).value?.displayName.trim() ?? '';
    final stats = periodStats(data, _types[index], scope, on: day);
    final isNow = stats.period.contains(today);

    String nameOf(String id, String engineName) {
      if (id == data.currentUserId) {
        if (profileName.isNotEmpty) return profileName;
        return engineName.isNotEmpty ? engineName : AppStrings.you;
      }
      return engineName.isNotEmpty ? engineName : AppStrings.yourPartner;
    }

    final meName = nameOf(data.currentUserId, data.me.name);
    String partnerName() {
      for (final m in household?.members ?? const []) {
        if (m.userId != data.currentUserId) return m.label;
      }
      return AppStrings.yourPartner;
    }

    final mode = hasPartner && scope == Scope.ours
        ? AppStrings.sharedBudget(meName, partnerName())
        : AppStrings.separateBudget(meName);

    final athena = stats.athena;
    final focus = stats.members.firstWhere(
      (m) => m.memberId == athena.memberId,
      orElse: () => stats.members.first,
    );
    final focusName = nameOf(focus.memberId, focus.name);
    final period = _periodWords[index];
    final detail = athena.status == BudgetStatus.noBudget
        ? AthenaCopy.render(
            athena,
            name: focusName,
            currency: currency,
            period: period,
          )
        : AppStrings.planUsed(
            displayPercent(athena.pctBps),
            period,
            StatsSpec.whole(athena.spent, currency),
            StatsSpec.whole(athena.budget, currency),
          );

    // Wait for the real figures, or she would announce "No budget" while
    // they load.
    final status = ref.watch(pageStatusProvider);
    final loaded =
        status == PageStatus.ready && !ref.watch(myProfileProvider).isLoading;
    final news = StatsNoticeData(
      status: athena.status,
      title: AppStrings.statusTitle(focusName, athena.status),
      detail: detail,
    );
    // Athena talks about now, not about a day long gone.
    final notice = loaded && isNow && !_closed.containsValue(news)
        ? news
        : null;

    final categoryOrder = [for (final c in stats.categories) c.categoryId];
    final members = stats.members;
    final pair = members.length > 1;
    final stacked = TextRoom.stacked(context);

    return SkeletonScope(
      show: status != PageStatus.ready,
      animate: status == PageStatus.loading,
      child: ColoredBox(
        color: StatsSpec.page(context),
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = math.min(
              box.maxWidth / StatisticsScreen.frameWidth,
              1.25,
            );
            final insets = MediaQuery.paddingOf(context);
            // Figma's button would start 3 px above the status bar's end; 17
            // more puts it 14 px under, where Home has it.
            final top = insets.top / scale + 17;
            return TopBarTint(
              page: StatsSpec.page(context),
              header: TopBarHeader(
                left:
                    (box.maxWidth - StatisticsScreen.frameWidth * scale) / 2 -
                    4 * scale,
                width: 397 * scale,
                bottom:
                    (_Header.bottom - 44 + top + _Header.grow(context)) * scale,
                colors: HomeSpec.header(context),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      controller: _page,
                      child: Center(
                        child: SizedBox(
                          width: StatisticsScreen.frameWidth * scale,
                          child: FittedBox(
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: StatisticsScreen.frameWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _Header(
                                    top: top,
                                    mode: mode,
                                    index: index,
                                    onTab: ref
                                        .read(statsViewProvider.notifier)
                                        .showTab,
                                    onPartner: () => showPartnerSheet(context),
                                    onMode: hasPartner
                                        ? () => ref
                                              .read(scopeProvider.notifier)
                                              .select(
                                                scope == Scope.mine
                                                    ? Scope.ours
                                                    : Scope.mine,
                                              )
                                        : () => showPartnerSheet(context),
                                  ),
                                  const SyncStrip(
                                    width: 358,
                                    padding: EdgeInsets.fromLTRB(16, 0, 0, 10),
                                  ),
                                  EntranceMotion(
                                    delay: const Duration(milliseconds: 140),
                                    offsetY: 10,
                                    child: TourMark(
                                      TourSpot.calendar,
                                      child: StatsCalendar(
                                        today: today,
                                        selected: day,
                                        period: stats.period,
                                        totals: dayTotals(data, scope),
                                        currency: currency,
                                        onDay: ref
                                            .read(statsViewProvider.notifier)
                                            .showDay,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Padding(
                                    padding: const EdgeInsets.only(left: 16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _Rise(
                                          index: 0,
                                          child: TourMark(
                                            TourSpot.breakdown,
                                            child: StatsSpendingCard(
                                              title: _titles[index],
                                              badge: scope == Scope.mine
                                                  ? AppStrings.personal
                                                  : AppStrings.sharedBadge,
                                              stats: stats,
                                              categoryNames: names,
                                              currency: currency,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        _Rise(
                                          index: 1,
                                          child: StatsTransactionsCard(
                                            rows: transactionsIn(
                                              data,
                                              scope,
                                              stats.period,
                                            ),
                                            period: stats.period,
                                            isNow: isNow,
                                            categoryNames: names,
                                            categoryOrder: categoryOrder,
                                            currency: currency,
                                            ownerName: scope == Scope.mine
                                                ? null
                                                : (e) => nameOf(
                                                    e.ownerId,
                                                    data.members
                                                            .where(
                                                              (m) =>
                                                                  m.id ==
                                                                  e.ownerId,
                                                            )
                                                            .firstOrNull
                                                            ?.name ??
                                                        '',
                                                  ),
                                            onAdd: () =>
                                                showAddEntrySheet(context),
                                            me: data.currentUserId,
                                            onEntry: (row) =>
                                                showEditEntrySheet(
                                                  context,
                                                  row,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        _Rise(
                                          index: 2,
                                          // Side by side, or under each
                                          // other with larger text.
                                          child: Flex(
                                            direction: stacked
                                                ? Axis.vertical
                                                : Axis.horizontal,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (
                                                var i = 0;
                                                i < members.length;
                                                i++
                                              ) ...[
                                                if (i > 0)
                                                  const SizedBox.square(
                                                    dimension: 10,
                                                  ),
                                                StatsMemberCard(
                                                  result: members[i],
                                                  name: nameOf(
                                                    members[i].memberId,
                                                    members[i].name,
                                                  ),
                                                  currency: currency,
                                                  categoryNames: names,
                                                  categoryOrder: categoryOrder,
                                                  width: pair && !stacked
                                                      ? 174
                                                      : 358,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        _Rise(
                                          index: 3,
                                          child: StatsSnapshotCard(
                                            title: AppStrings.combinedSnapshot,
                                            snapshot: stats.snapshot,
                                            currency: currency,
                                          ),
                                        ),
                                        // Room for the floating nav bar, and for
                                        // the notice while it is up.
                                        SizedBox(
                                          height:
                                              97 +
                                              (insets.bottom + _noticeHeight) /
                                                  scale,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: AthenaNotification.aboveNav + insets.bottom,
                    child: Center(
                      child: StatsPinnedNotice(
                        notice: notice,
                        scale: scale,
                        onClose: () => setState(() => _closed[index] = news),
                        onHeight: (h) {
                          if (mounted) setState(() => _noticeHeight = h);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Rise extends StatelessWidget {
  const _Rise({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => EntranceMotion(
    delay: Duration(milliseconds: 160 + 80 * index),
    offsetY: 14,
    child: child,
  );
}

/// The blue header: title, partner button, mode chip and period tabs.
/// Everything lines up on one column, [StatsSpec.headerInner] wide, with
/// 12 px between the rows and 14 px around them. The y values include
/// Figma's 44 px status bar.
class _Header extends StatelessWidget {
  const _Header({
    required this.top,
    required this.mode,
    required this.index,
    required this.onTab,
    required this.onPartner,
    required this.onMode,
  });

  final double top;
  final String mode;
  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onPartner;
  final VoidCallback onMode;

  static const double bottom = 195;

  /// How much taller larger text makes the chip, and so the header.
  static double grow(BuildContext c) => StatsModeChip.height(c) - 32;

  double _y(double figmaY) => figmaY - 44 + top;

  @override
  Widget build(BuildContext context) {
    final grow = _Header.grow(context);
    return SizedBox(
      height: _y(bottom + 10) + grow,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Header Area Gradient, to both edges like Home's: x -4, w 397,
          // radius 39.
          Positioned(
            left: -4,
            width: 397,
            top: -60,
            height: _y(bottom) + 60 + grow,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: HomeSpec.header(context)),
                borderRadius: BorderRadius.all(Radius.circular(39)),
              ),
            ),
          ),
          Positioned(
            left: StatsSpec.headerLeft,
            top: _y(41),
            width: StatsSpec.headerInner - 52,
            height: 40, // centred on the partner button
            child: EntranceMotion(
              offsetY: 8,
              // Large already: it fills this line and no more.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.navStatistics,
                  style: HomeSpec.text(
                    context,
                    26,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left:
                StatsSpec.headerLeft +
                StatsSpec.headerInner -
                40 -
                HomePartnerButton.margin,
            top: _y(41) - HomePartnerButton.margin,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 120),
              fromScale: 0.6,
              offsetY: 0,
              curve: Motion.spring,
              child: HomePartnerButton(
                onPressed: onPartner,
                shadowY: 1,
                icon: 'assets/home/users_icon.png',
              ),
            ),
          ),
          Positioned(
            left: StatsSpec.headerLeft,
            top: _y(93) - StatsModeChip.margin,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 60),
              offsetY: 6,
              child: StatsModeChip(text: mode, onTap: onMode),
            ),
          ),
          Positioned(
            left: StatsSpec.headerLeft,
            top: _y(137) + grow,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 100),
              offsetY: 6,
              child: TourMark(
                TourSpot.periods,
                radius: 22,
                child: StatsPeriodTabs(index: index, onChanged: onTab),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
