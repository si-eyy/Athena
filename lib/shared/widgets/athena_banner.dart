import 'dart:math' as math;

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/athena/athena_presentation.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:athena/shared/widgets/athena_bubble.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:flutter/material.dart';

/// Athena's notice: a coloured strip with her figure standing on the left,
/// reaching above it, and a white speech bubble.
///
/// The colour comes from [color], else [status]. Her art comes from
/// [notice] (its own file, or its stand-in), else [art], else the art for
/// [status].
class AthenaBanner extends StatelessWidget {
  const AthenaBanner({
    required this.message,
    super.key,
    this.status,
    this.notice,
    this.art,
    this.title,
    this.titleColor,
    this.color,
    this.artHeight = AppSizes.bannerArtHeight,
    this.artWidth = AppSizes.bannerArtWidth,
    this.minHeight = AppSizes.bannerMinHeight,
    this.overhang = AppSizes.bannerOverhang,
    this.actionLabel,
    this.onAction,
    this.footer,
  });

  /// A button in the bubble, such as Undo.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Something under the words in the bubble, such as a larger button.
  final Widget? footer;

  final String message;
  final BudgetStatus? status;
  final AthenaNotice? notice;
  final AthenaArt? art;

  /// Bold line above [message] in the bubble.
  final String? title;
  final Color? titleColor;
  final Color? color;

  /// Her figure's size, and the strip's left column that holds it.
  final double artHeight;
  final double artWidth;
  final double minHeight;

  /// How far her figure reaches above the strip.
  final double overhang;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final strip =
        color ?? (status == null ? t.neutral : t.statusColor(status!));
    final figure = switch (notice) {
      final n? => AthenaNoticeImage(notice: n, height: artHeight),
      null => AthenaImage(
        art: art ?? athenaFor(status ?? BudgetStatus.noBudget).art,
        height: artHeight,
      ),
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(top: overhang),
          child: Container(
            width: double.infinity,
            // The bubble fills the strip, with the same margin over it, under
            // it and beside it.
            padding: EdgeInsets.fromLTRB(
              artWidth,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: strip,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, minHeight - 2 * AppSpacing.md),
              ),
              child: AthenaBubble(
                message: message,
                title: title,
                titleColor: titleColor,
                actionLabel: actionLabel,
                onAction: onAction,
                footer: footer,
              ),
            ),
          ),
        ),
        Positioned(left: AppSpacing.xs, bottom: 0, child: figure),
      ],
    );
  }
}
