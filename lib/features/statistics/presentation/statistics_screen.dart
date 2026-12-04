import 'package:athena/core/athena/athena_copy.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';

/// Placeholder Statistics driven by the engine's `periodStats` with no rows.
/// With no budget it shows the neutral No budget state and Athena's prompt.
/// TODO(Phase 6): member cards, combined snapshot, shared view, real data.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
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
    final t = context.tokens;
    // TODO(Phase 6): currency and name come from the profile.
    const currency = kPhp;
    final stats = periodStats(emptyEngineData(), _types[_index], Scope.mine);
    final status = stats.snapshot.status;

    return ListView(
      padding: EdgeInsets.only(
        bottom: AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        GradientHeader(
          title: AppStrings.navStatistics,
          child: SegmentedTabs(
            glass: true,
            labels: const [
              AppStrings.daily,
              AppStrings.weekly,
              AppStrings.monthly,
            ],
            selectedIndex: _index,
            onChanged: (i) => setState(() => _index = i),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SpendSummaryCard(
            title: _titles[_index],
            subtitle: AppStrings.distribution,
            badge: AppStrings.personal,
            categories: stats.categories,
            categoryNames: kSeedCategoryNames,
            totalSpent: stats.totalSpent,
            currency: currency,
            centerCaption: AppStrings.total,
            footer: LinearProgressBarThick(
              fillBps: stats.snapshot.fillBps,
              color: t.statusColor(status),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: AthenaBanner(
            status: status,
            message: AthenaCopy.render(
              stats.athena,
              name: 'there',
              currency: currency,
              period: _periodWords[_index],
            ),
          ),
        ),
      ],
    );
  }
}
