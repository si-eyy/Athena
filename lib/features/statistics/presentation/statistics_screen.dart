import 'package:athena/core/athena/athena_copy.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Statistics from the engine's `periodStats` on the user's rows. With no
/// budget it shows the neutral No budget state and Athena's prompt.
/// TODO(Phase 6): rebuild to Figma; member cards and the combined snapshot.
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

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
    final t = context.tokens;
    final currency = ref.watch(myCurrencyProvider);
    final stats = periodStats(
      ref.watch(engineDataProvider),
      _types[_index],
      ref.watch(effectiveScopeProvider),
    );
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
            categoryNames: ref.watch(categoryNamesProvider),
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
