import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:flutter/material.dart';

/// Onboarding progress: [total] segments (8 by default) with a small Athena
/// sprite that walks along the bar. At 0 she is at the far left, at [total]
/// at the far right.
class ProgressSegmentsBar extends StatelessWidget {
  const ProgressSegmentsBar({
    required this.filled,
    super.key,
    this.total = 8,
    this.sprite = AthenaArt.walk,
  });

  final int filled;
  final int total;
  final AthenaArt sprite;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final step = filled < 0 ? 0 : (filled > total ? total : filled);
    return LayoutBuilder(
      builder: (context, constraints) {
        final travel = constraints.maxWidth - AppSizes.progressSprite;
        final x = travel <= 0 ? 0.0 : travel * step / total;
        return Semantics(
          container: true,
          label: AppStrings.stepOf(step, total),
          child: ExcludeSemantics(
            child: SizedBox(
              height:
                  AppSizes.progressSprite + AppSpacing.xs + AppSizes.segmentBar,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Row(
                      children: [
                        for (var i = 0; i < total; i++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs / 2,
                              ),
                              child: Container(
                                height: AppSizes.segmentBar,
                                decoration: BoxDecoration(
                                  color: i < step ? t.primary : t.track,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    left: x,
                    top: 0,
                    child: AthenaImage(
                      art: sprite,
                      width: AppSizes.progressSprite,
                      height: AppSizes.progressSprite,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
