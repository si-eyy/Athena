import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/app_card.dart';
import 'package:athena/shared/widgets/donut_chart.dart';
import 'package:athena/shared/widgets/legend_row.dart';
import 'package:flutter/material.dart';

/// Monthly Spending (Home) and Spending distribution (Statistics): title,
/// optional badge, donut with center total, one legend row per category, and
/// an optional footer for the progress line.
class SpendSummaryCard extends StatelessWidget {
  const SpendSummaryCard({
    required this.title,
    required this.categories,
    required this.categoryNames,
    required this.totalSpent,
    required this.currency,
    required this.centerCaption,
    super.key,
    this.subtitle,
    this.badge,
    this.footer,
  });

  final String title;
  final String? subtitle;

  /// Small chip at the top right, such as This Month or Shared.
  final String? badge;

  /// Engine category totals in sort order.
  final List<CategoryTotal> categories;

  /// Category id to display name.
  final Map<String, String> categoryNames;
  final Money totalSpent;
  final Currency currency;
  final String centerCaption;

  /// Progress line and labels, composed by the screen from engine output.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < categories.length; i++)
          LegendRow(
            color: t.categoryColor(i),
            label:
                categoryNames[categories[i].categoryId] ??
                categories[i].categoryId,
            percentText: displayPercent(categories[i].shareBps),
          ),
      ],
    );

    final donut = DonutChart(
      categories: categories,
      centerValue: totalSpent.format(currency, showFraction: false),
      centerCaption: centerCaption,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle.copyWith(color: t.onCard),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppTextStyles.caption.copyWith(
                          color: t.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: t.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    badge!,
                    style: AppTextStyles.caption.copyWith(
                      color: t.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < AppSizes.compactCardWidth) {
                return Column(
                  children: [
                    Center(child: donut),
                    const SizedBox(height: AppSpacing.md),
                    legend,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  donut,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: legend),
                ],
              );
            },
          ),
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.md),
            footer!,
          ],
        ],
      ),
    );
  }
}
