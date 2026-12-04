import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:athena/shared/widgets/buttons.dart';
import 'package:athena/shared/widgets/progress_segments_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Placeholder for the Starting Point screen only. TODO(Phase 5): the full
/// eight-step flow, name and currency, profile and household creation.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.card,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              const ProgressSegmentsBar(filled: 0),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.athenaIntro,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: t.textMuted),
              ),
              const Expanded(
                child: Center(
                  child: AthenaImage(art: AthenaArt.wave, height: 220),
                ),
              ),
              PrimaryGradientButton(
                label: AppStrings.letsGetStarted,
                onPressed: () =>
                    ref.read(sessionProvider.notifier).completeOnboarding(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
