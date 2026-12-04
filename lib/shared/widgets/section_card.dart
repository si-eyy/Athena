import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/app_card.dart';
import 'package:flutter/material.dart';

/// White card with a title and content: To Pay, Savings Goal, Recent
/// Transactions, User Info, Preferences.
class SectionCard extends StatelessWidget {
  const SectionCard({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.cardTitle.copyWith(color: t.onCard)),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}
