import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_bubble.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:athena/shared/widgets/buttons.dart';
import 'package:flutter/material.dart';

enum SpotlightShape { circle, roundedRect }

/// The on-screen rectangle of the widget behind [key], or null if it is not
/// laid out yet. Use it to find the tutorial target.
Rect? rectOfKey(GlobalKey key) {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Dims the screen, cuts a spotlight around [target], and shows Athena with
/// a speech bubble. Place it so it fills the screen (for example as the last
/// child of a full-screen Stack), so [target] in global coordinates lines up.
///
/// Taps inside the spotlight call [onTargetTap], taps on the dim area call
/// [onScrimTap], and the Skip Tour pill calls [onSkip]. The caller owns the
/// tutorial step (it is stored in the profile so it can resume).
class TutorialOverlay extends StatelessWidget {
  const TutorialOverlay({
    required this.message,
    required this.onSkip,
    super.key,
    this.target,
    this.shape = SpotlightShape.circle,
    this.padding = AppSpacing.sm,
    this.art = AthenaArt.speechPointing,
    this.onTargetTap,
    this.onScrimTap,
  });

  final String message;
  final VoidCallback onSkip;
  final Rect? target;
  final SpotlightShape shape;
  final double padding;
  final AthenaArt art;
  final VoidCallback? onTargetTap;
  final VoidCallback? onScrimTap;

  Path? _hole() {
    final r = target;
    if (r == null) return null;
    switch (shape) {
      case SpotlightShape.circle:
        return Path()..addOval(
          Rect.fromCircle(
            center: r.center,
            radius: r.longestSide / 2 + padding,
          ),
        );
      case SpotlightShape.roundedRect:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            r.inflate(padding),
            const Radius.circular(AppRadius.card),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hole = _hole();
    final top = MediaQuery.paddingOf(context).top;

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final r = target;

        final bubble = Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AthenaImage(art: art, height: AppSizes.tutorialArt),
            Expanded(child: AthenaBubble(message: message)),
          ],
        );

        final Widget placed;
        if (r == null) {
          placed = Positioned.fill(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: bubble,
              ),
            ),
          );
        } else if (r.center.dy > height / 2) {
          placed = Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: height - r.top + padding + AppSpacing.md,
            child: bubble,
          );
        } else {
          placed = Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: r.bottom + padding + AppSpacing.md,
            child: bubble,
          );
        }

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  if (hole != null && hole.contains(details.localPosition)) {
                    onTargetTap?.call();
                  } else {
                    onScrimTap?.call();
                  }
                },
                child: CustomPaint(
                  painter: _ScrimPainter(
                    color: t.black.withValues(alpha: 0.65),
                    hole: hole,
                  ),
                ),
              ),
            ),
            placed,
            Positioned(
              top: top + AppSpacing.sm,
              right: AppSpacing.md,
              child: OutlineButton(
                label: AppStrings.skipTour,
                onPressed: onSkip,
                compact: true,
                expand: false,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter({required this.color, required this.hole});

  final Color color;
  final Path? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final path = hole == null
        ? full
        : Path.combine(PathOperation.difference, full, hole!);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.color != color || old.hole != hole;
}
