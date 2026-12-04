import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Category donut with a center label. Slice sizes are the engine's category
/// shares, so the chart always agrees with the legend. With nothing spent it
/// draws a plain gray ring.
class DonutChart extends StatelessWidget {
  const DonutChart({
    required this.categories,
    required this.centerValue,
    super.key,
    this.centerCaption,
    this.size = AppSizes.donutSize,
    this.semanticsLabel,
  });

  /// Engine category totals, in category sort order.
  final List<CategoryTotal> categories;

  /// Already formatted by the engine, for example `₱0`.
  final String centerValue;
  final String? centerCaption;
  final double size;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasData = categories.any((c) => c.shareBps > 0);
    const thickness = AppSizes.donutThickness;

    final sections = hasData
        ? <PieChartSectionData>[
            for (var i = 0; i < categories.length; i++)
              if (categories[i].shareBps > 0)
                PieChartSectionData(
                  value: categories[i].shareBps.toDouble(),
                  color: t.categoryColor(i),
                  radius: thickness,
                  showTitle: false,
                ),
          ]
        : <PieChartSectionData>[
            PieChartSectionData(
              value: 1,
              color: t.track,
              radius: thickness,
              showTitle: false,
            ),
          ];

    return Semantics(
      container: true,
      label: semanticsLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: size / 2 - thickness,
                sectionsSpace: hasData ? 2 : 0,
                startDegreeOffset: -90,
                borderData: FlBorderData(show: false),
                pieTouchData: PieTouchData(enabled: false),
              ),
              duration: Duration.zero,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: thickness + AppSpacing.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      centerValue,
                      maxLines: 1,
                      style: AppTextStyles.mediumAmount.copyWith(
                        color: t.onCard,
                      ),
                    ),
                  ),
                  if (centerCaption != null)
                    Text(
                      centerCaption!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label.copyWith(color: t.textMuted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
