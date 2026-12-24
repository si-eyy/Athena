import 'dart:math' as math;

import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_shadows.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/tab_transition.dart';
import 'package:flutter/material.dart';

class NavPillItem {
  const NavPillItem({required this.icon, required this.label});

  /// TODO(design): swap for the SVG outline icon set (flutter_svg).
  final IconData icon;
  final String label;
}

/// Floating bottom navigation pill. The selected item opens to show its
/// label while the last one closes, in step with the page above.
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
        child: LayoutBuilder(
          builder: (context, box) {
            // What is left for a label once every circle has its place. It
            // may cut the label short on narrow screens or large text. The
            // opening and closing labels share it, so they never overflow.
            final n = items.length;
            final room = math.max(
              0.0,
              box.maxWidth -
                  n * _NavItem.closedWidth -
                  (n - 1) * AppSpacing.xs -
                  _NavItem.openExtra,
            );
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < n; i++)
                  Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : AppSpacing.xs),
                    child: _NavItem(
                      item: items[i],
                      selected: i == selectedIndex,
                      maxLabel: room,
                      onTap: () => onChanged(i),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.maxLabel,
    required this.onTap,
  });

  static const double _icon = 22;
  static const double _side = AppSpacing.sm + AppSpacing.xs;

  static const double closedWidth = _icon + 2 * _side;

  /// How much wider an open item is than its circle, the label aside.
  static const double openExtra = 2 * (AppSpacing.md - _side) + AppSpacing.xs;

  final NavPillItem item;
  final bool selected;
  final double maxLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: Motion.reduced(context)
              ? Duration.zero
              : TabTransition.duration,
          curve: Curves.easeOutCubic,
          builder: (context, open, _) {
            final color = Color.lerp(t.navy, t.primary, open);
            return Container(
              height: AppSizes.navItem,
              padding: EdgeInsets.symmetric(
                horizontal: _side + (AppSpacing.md - _side) * open,
              ),
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: BoxShadow.lerpList(null, AppShadows.selected, open),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.icon, size: _icon, color: color),
                  if (open > 0)
                    ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: open,
                        child: Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.xs),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxLabel),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyStrong.copyWith(
                                color: color?.withValues(alpha: open),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
