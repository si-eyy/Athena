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
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/material.dart';

class NavPillItem {
  const NavPillItem({
    required this.icon,
    required this.label,
    this.selectedIcon,
    this.spot,
  });

  /// TODO(design): swap for the SVG outline icon set (flutter_svg).
  final IconData icon;

  /// The filled version, shown while the tab is open.
  final IconData? selectedIcon;
  final String label;

  /// What Athena's tour calls this tab, if she points at it.
  final TourSpot? spot;
}

/// Floating bottom navigation pill. The selected item opens to show its
/// label while the last one closes, in step with the page above, and its
/// icon pops as it fills in.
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
    // Every tab and Athena's button must stay on one line, so the label
    // grows only a little with the phone's text size.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: DecoratedBox(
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
                      padding: EdgeInsets.only(
                        left: i == 0 ? 0 : AppSpacing.xs,
                      ),
                      child: _marked(
                        items[i].spot,
                        _NavItem(
                          item: items[i],
                          selected: i == selectedIndex,
                          maxLabel: room,
                          onTap: () => onChanged(i),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

Widget _marked(TourSpot? spot, Widget item) => spot == null
    ? item
    : TourMark(spot, radius: AppSizes.navItem / 2, child: item);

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
                  _NavIcon(item: item, selected: selected, color: color),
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

/// The outline icon, and the filled one over it while the tab is open. It
/// dips and springs back when the tab opens.
class _NavIcon extends StatefulWidget {
  const _NavIcon({
    required this.item,
    required this.selected,
    required this.color,
  });

  final NavPillItem item;
  final bool selected;
  final Color? color;

  @override
  State<_NavIcon> createState() => _NavIconState();
}

class _NavIconState extends State<_NavIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 0.72,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 22,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0.72,
        end: 1.18,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 38,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.18,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 40,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(_NavIcon old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected && !Motion.reduced(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final filled = item.selectedIcon;
    return ScaleTransition(
      scale: _scale,
      child: Stack(
        children: [
          Icon(item.icon, size: _NavItem._icon, color: widget.color),
          if (filled != null)
            AnimatedOpacity(
              opacity: widget.selected ? 1 : 0,
              duration: Motion.reduced(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              child: Icon(filled, size: _NavItem._icon, color: widget.color),
            ),
        ],
      ),
    );
  }
}
