import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// The blue sparkle circle beside the nav pill that opens Athena's chat.
/// Exactly as tall as the pill, so their tops and bottoms line up.
class AthenaAiButton extends StatelessWidget {
  const AthenaAiButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  /// The pill's height: a nav item plus its padding above and below.
  static const double size = AppSizes.navItem + AppSpacing.xs * 2;

  /// Space between the pill and the button (16 px at the sample's 44 px).
  static const double gap = 19;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.askAthena,
      excludeSemantics: true,
      child: Tooltip(
        message: AppStrings.askAthena,
        child: PressMotion(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.headerEnd, AppColors.primary],
                ),
                // The same lift as the pill.
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.10),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 26,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
