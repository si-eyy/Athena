import 'dart:math' as math;

import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// White speech bubble. With [tailOnLeft] a small tail points left, toward
/// Athena's portrait. An optional bold [title] sits above the message; a
/// message on its own is a little larger.
class AthenaBubble extends StatelessWidget {
  const AthenaBubble({
    required this.message,
    super.key,
    this.tailOnLeft = true,
    this.title,
    this.titleColor,
    this.actionLabel,
    this.onAction,
    this.footer,
  });

  /// A button beside the message, such as Undo.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Something under the words, such as a larger button.
  final Widget? footer;

  final String message;
  final bool tailOnLeft;
  final String? title;

  /// Colour of [title]; the card text colour when null.
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tail = tailOnLeft ? AppSizes.bubbleTail : 0.0;
    return CustomPaint(
      painter: _BubblePainter(
        color: t.card,
        tail: tail,
        radius: AppRadius.cardSmall,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md + tail,
          10,
          AppSpacing.md,
          10,
        ),
        child: _withAction(
          t,
          Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title case final title?) ...[
                Text(
                  title,
                  style: AppTextStyles.caption.copyWith(
                    color: titleColor ?? t.onCard,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                message,
                style: title == null
                    ? AppTextStyles.bodyStrong.copyWith(
                        color: t.onCard,
                        fontWeight: FontWeight.w500,
                      )
                    : AppTextStyles.caption.copyWith(color: t.onCard),
              ),
              if (footer case final footer?) ...[
                const SizedBox(height: AppSpacing.sm),
                footer,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _withAction(AthenaTokens t, Widget words) {
    final label = actionLabel;
    if (label == null || onAction == null) return words;
    return Row(
      children: [
        Expanded(child: words),
        Semantics(
          container: true,
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onAction,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: t.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter({
    required this.color,
    required this.tail,
    required this.radius,
  });

  final Color color;
  final double tail;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(tail, 0, size.width - tail, size.height);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(radius)));
    if (tail > 0) {
      // Beside her face: she stands at the bottom of a taller bubble.
      final y = size.height >= 64
          ? math.max(32.0, size.height - 54)
          : size.height / 2;
      // Drawn the same way round as the body: the other way cuts a thin
      // line where the two meet.
      path
        ..moveTo(tail + 1, y - 8)
        ..lineTo(tail + 1, y + 8)
        ..lineTo(0, y)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.color != color || old.tail != tail || old.radius != radius;
}
