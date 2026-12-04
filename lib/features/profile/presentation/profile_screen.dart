import 'package:athena/core/router/session.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/household/presentation/partner_card.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Profile with the Partner card (Phase 5). TODO(Phase 6/7): profile card
/// with avatar, editable fields, working toggles.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;

    Widget toggle(String label) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(color: t.onCard),
          ),
        ),
        const Switch(value: false, onChanged: null),
      ],
    );

    return ListView(
      padding: EdgeInsets.only(
        bottom: AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        const GradientHeader(title: AppStrings.profileTitle),
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          child: PartnerCard(),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: OutlineButton(
            label: AppStrings.signOut,
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: SectionCard(
            title: AppStrings.userInfo,
            child: Column(
              children: [
                AppTextField(label: AppStrings.displayName, enabled: false),
                SizedBox(height: AppSpacing.sm),
                AppTextField(label: AppStrings.emailAddress, enabled: false),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SectionCard(
            title: AppStrings.preferences,
            child: Column(
              children: [
                toggle(AppStrings.notification),
                toggle(AppStrings.darkMode),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
