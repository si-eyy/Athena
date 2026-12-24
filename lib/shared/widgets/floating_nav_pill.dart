import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_shadows.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

class NavPillItem {
  const NavPillItem({required this.icon, required this.label});

  /// TODO(design): swap for the SVG outline icon set (flutter_svg).
  final IconData icon;
  final String label;
}

/// Floating bottom navigation pill. The selected item expands to show its
/// label.
class FloatingNavPill extends StatelessWidget {
  const FloatingNavPill({
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<NavPillItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: t.headerGradient,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        // A soft navy drop shadow lifts the pill off the page (no stroke).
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
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++)
              // The selected item may shrink its label on narrow screens or
              // large text scales. The others keep their circle size.
              Flexible(
                flex: i == selectedIndex ? 1 : 0,
                fit: FlexFit.loose,
                child: Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : AppSpacing.xs),
                  child: _NavItem(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onChanged(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavPillItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = selected ? t.primary : t.navy;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: AppSizes.navItem,
          constraints: const BoxConstraints(minWidth: AppSizes.navItem),
          padding: EdgeInsets.symmetric(
            horizontal: selected
                ? AppSpacing.md
                : AppSpacing.sm + AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: selected ? AppShadows.selected : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 22, color: color),
              if (selected) ...[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(color: color),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
