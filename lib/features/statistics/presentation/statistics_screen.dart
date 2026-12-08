import 'dart:math' as math;

import 'package:athena/core/athena/athena_copy.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Statistics, built to the Figma frames "Statistics Daily Solo" (155:577)
/// and "Statistics Daily Shared" (155:411): spending by category against
/// the period budget, each person's budget, the combined snapshot and a
/// status banner. Laid out on the 390 px frame and scaled like Home.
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

  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(myCurrencyProvider);
    final data = ref.watch(engineDataProvider);
    final scope = ref.watch(effectiveScopeProvider);
    final household = ref.watch(householdProvider).value;
    final hasPartner = household?.hasPartner ?? false;
    final names = ref.watch(categoryNamesProvider);
    final profileName =
        ref.watch(myProfileProvider).value?.displayName.trim() ?? '';
    final stats = periodStats(data, _types[_index], scope);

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
    final period = _periodWords[_index];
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

    final members = stats.members;
    final pair = members.length > 1;

    return ColoredBox(
      color: StatsSpec.page,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = math.min(
            box.maxWidth / StatisticsScreen.frameWidth,
            1.25,
          );
          final insets = MediaQuery.paddingOf(context);
          return SingleChildScrollView(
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
                          top: insets.top / scale,
                          mode: mode,
                          index: _index,
                          onTab: (i) => setState(() => _index = i),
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
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Rise(
                                index: 0,
                                child: StatsSpendingCard(
                                  title: _titles[_index],
                                  badge: scope == Scope.mine
                                      ? AppStrings.personal
                                      : AppStrings.sharedBadge,
                                  stats: stats,
                                  categoryNames: names,
                                  currency: currency,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _Rise(
                                index: 1,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (
                                      var i = 0;
                                      i < members.length;
                                      i++
                                    ) ...[
                                      if (i > 0) const SizedBox(width: 10),
                                      StatsMemberCard(
                                        result: members[i],
                                        name: nameOf(
                                          members[i].memberId,
                                          members[i].name,
                                        ),
                                        currency: currency,
                                        categoryNames: names,
                                        width: pair ? 174 : 358,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _Rise(
                                index: 2,
                                child: StatsSnapshotCard(
                                  title: AppStrings.combinedSnapshot,
                                  snapshot: stats.snapshot,
                                  currency: currency,
                                ),
                              ),
                              const SizedBox(height: 13),
                              _Rise(
                                index: 3,
                                child: StatsStatusBanner(
                                  status: athena.status,
                                  title: AppStrings.statusTitle(
                                    focusName,
                                    athena.status,
                                  ),
                                  detail: detail,
                                ),
                              ),
                              // Room for the floating nav bar.
                              SizedBox(height: 97 + insets.bottom / scale),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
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
/// Figma y values include its 44 px status bar.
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

  double _y(double figmaY) => figmaY - 44 + top;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // The first card starts at Figma y 203.
      height: _y(203),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Header Area Gradient: x 6, w 378, ends at y 182, radius 22.
          Positioned(
            left: 6,
            width: 378,
            top: -60,
            height: _y(182) + 60,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [HomeSpec.blue, HomeSpec.headerEnd],
                ),
                borderRadius: BorderRadius.all(Radius.circular(22)),
              ),
            ),
          ),
          Positioned(
            left: 6,
            width: 160,
            top: _y(48),
            child: EntranceMotion(
              offsetY: 8,
              child: Text(
                AppStrings.navStatistics,
                textAlign: TextAlign.center,
                style: HomeSpec.text(
                  26,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Positioned(
            left: 327,
            top: _y(41),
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
            left: 23,
            top: _y(90),
            child: EntranceMotion(
              delay: const Duration(milliseconds: 60),
              offsetY: 6,
              child: StatsModeChip(text: mode, onTap: onMode),
            ),
          ),
          Positioned(
            left: 19,
            top: _y(134),
            child: EntranceMotion(
              delay: const Duration(milliseconds: 100),
              offsetY: 6,
              child: StatsPeriodTabs(index: index, onChanged: onTab),
            ),
          ),
        ],
      ),
    );
  }
}
