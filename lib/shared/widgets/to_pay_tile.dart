import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_format.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';

/// A bill to pay: name, due date, amount, and a checkbox. Ticking it pays
/// the item (the repository does the work, this widget only reports it).
class ToPayTile extends StatelessWidget {
  const ToPayTile({
    required this.item,
    required this.currency,
    required this.checked,
    required this.onChanged,
    super.key,
    this.isOverdue = false,
  });

  final ToPayItem item;
  final Currency currency;
  final bool checked;
  final ValueChanged<bool>? onChanged;

  /// From the engine's `nextPaymentDue` or a date comparison in the engine.
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong.copyWith(color: t.onCard),
              ),
              Text(
                AppStrings.dueOn(AppFormat.date(item.dueDate)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: isOverdue && !checked ? t.danger : t.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          item.amount.format(currency),
          maxLines: 1,
          style: AppTextStyles.bodyStrong.copyWith(color: t.onCard),
        ),
        Semantics(
          label: item.name,
          child: Checkbox(
            value: checked,
            activeColor: t.primary,
            side: BorderSide(color: t.textMuted, width: 1.5),
            onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
          ),
        ),
      ],
    );
  }
}
