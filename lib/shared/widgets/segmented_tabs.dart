import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_shadows.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// Pill segmented control: Daily | Weekly | Monthly, Expenses | Income.
/// Set [glass] when it sits on the blue header.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
    this.glass = false,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.pill);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: glass ? t.glassFill : t.track,
        borderRadius: radius,
        border: glass ? Border.all(color: t.glassBorder) : null,
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                label: labels[i],
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    // Inside the slot, so the whole 44 px takes taps.
                    margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    height: AppSizes.segmentHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selectedIndex ? t.card : null,
                      borderRadius: radius,
                      boxShadow: i == selectedIndex
                          ? AppShadows.selected
                          : null,
                    ),
                    // The largest text shrinks to fit, so no word is cut.
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: i == selectedIndex
                                ? (glass ? t.primary : t.onCard)
                                : (glass ? t.onGradient : t.textMuted),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Text-only tabs on the blue sheet. The active tab is bold and brighter.
class SheetTabs extends StatelessWidget {
  const SheetTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selectedIndex,
              label: labels[i],
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: SizedBox(
                  height: AppSizes.buttonHeight,
                  child: Center(
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (i == selectedIndex
                                  ? AppTextStyles.bodyStrong
                                  : AppTextStyles.body)
                              .copyWith(
                                color: i == selectedIndex
                                    ? t.onGradient
                                    : t.onGradient.withValues(alpha: 0.6),
                              ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
