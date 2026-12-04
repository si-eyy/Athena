import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Partner section on Profile: who is in the household, and the + button
/// that opens the partner sheet (Figma "Profile Tuts Partner 5").
class PartnerCard extends ConsumerWidget {
  const PartnerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final household = ref.watch(householdProvider);
    final me = ref.watch(currentUserIdProvider);

    final Widget body = switch (household) {
      AsyncData(:final value) when value != null && value.hasPartner => Column(
        children: [
          for (final m in value.members)
            _Member(member: m, isMe: m.userId == me),
        ],
      ),
      AsyncError() => Row(
        children: [
          Expanded(
            child: Text(
              AppStrings.householdLoadFailed,
              style: AppTextStyles.caption.copyWith(color: t.danger),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(householdProvider),
            child: const Text(AppStrings.retry),
          ),
        ],
      ),
      AsyncLoading() when !household.hasValue => const Padding(
        padding: EdgeInsets.all(AppSpacing.sm),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      _ => Text(
        AppStrings.addBuddy,
        style: AppTextStyles.caption.copyWith(color: t.textMuted),
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.partner,
                  style: AppTextStyles.cardTitle.copyWith(color: t.onCard),
                ),
              ),
              _PlusButton(onPressed: () => showPartnerSheet(context)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          body,
        ],
      ),
    );
  }
}

/// The 35 px gradient + from the Figma profile card.
class _PlusButton extends StatelessWidget {
  const _PlusButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: AppStrings.addPartner,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onPressed,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                gradient: t.headerGradient,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 4,
                    offset: Offset(-2, 5),
                  ),
                ],
              ),
              child: Icon(Icons.add, color: t.onGradient, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

class _Member extends StatelessWidget {
  const _Member({required this.member, required this.isMe});

  final HouseholdMember member;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tags = [
      if (isMe) AppStrings.you,
      if (member.role == HouseholdRole.owner) AppStrings.owner,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: t.primary,
            child: Text(
              member.initial,
              style: AppTextStyles.bodyStrong.copyWith(color: t.onGradient),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              member.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyStrong.copyWith(color: t.onCard),
            ),
          ),
          if (tags.isNotEmpty)
            Text(
              tags.join(' · '),
              style: AppTextStyles.caption.copyWith(color: t.textMuted),
            ),
        ],
      ),
    );
  }
}
