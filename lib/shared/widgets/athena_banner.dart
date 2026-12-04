import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/athena/athena_presentation.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/athena_bubble.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:flutter/material.dart';

/// Statistics banner: a status-colored strip with Athena on the left,
/// reaching above it, and a white speech bubble. The status comes from the
/// engine and decides the color and the art. The message is rendered by
/// `AthenaCopy.render` from the engine's `AthenaMessageRef`.
class AthenaBanner extends StatelessWidget {
  const AthenaBanner({
    required this.status,
    required this.message,
    super.key,
    this.art,
  });

  final BudgetStatus status;
  final String message;

  /// Overrides the art chosen for the status.
  final AthenaArt? art;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final image = art ?? athenaFor(status).art;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSizes.bannerOverhang),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              minHeight: AppSizes.bannerMinHeight,
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSizes.bannerArtWidth,
              AppSpacing.sm + AppSpacing.xs,
              AppSpacing.sm + AppSpacing.xs,
              AppSpacing.sm + AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: t.statusColor(status),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AthenaBubble(message: message),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.xs,
          bottom: 0,
          child: AthenaImage(art: image, height: AppSizes.bannerArtHeight),
        ),
      ],
    );
  }
}
