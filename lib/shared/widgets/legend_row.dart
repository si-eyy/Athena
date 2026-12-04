import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// One legend row: category dot, name, percent. Pass the percent text from
/// the engine's `displayPercent`.
class LegendRow extends StatelessWidget {
  const LegendRow({
    required this.color,
    required this.label,
    required this.percentText,
    super.key,
  });

  final Color color;
  final String label;
  final String percentText;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs / 2),
      child: Row(
        children: [
          Container(
            width: AppSizes.dot,
            height: AppSizes.dot,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: t.onCard),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            percentText,
            style: AppTextStyles.caption.copyWith(
              color: t.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
