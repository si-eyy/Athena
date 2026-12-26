import 'dart:math' as math;

import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// White speech bubble. With [tailOnLeft] a small tail points left, toward
/// Athena's portrait. An optional bold [title] sits above the message.
class AthenaBubble extends StatelessWidget {
  const AthenaBubble({
    required this.message,
    super.key,
    this.tailOnLeft = true,
    this.title,
    this.titleColor,
    this.actionLabel,
    this.onAction,
  });

  /// A button beside the message, such as Undo.
  final String? actionLabel;
  final VoidCallback? onAction;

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
          AppSpacing.sm + AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.sm + AppSpacing.xs,
        ),
        child: _withAction(
          t,
          Column(
            mainAxisSize: MainAxisSize.min,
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
                style: AppTextStyles.caption.copyWith(color: t.onCard),
              ),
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
      final y = math.min(size.height / 2, 28.0);
      path
        ..moveTo(tail + 1, y - 8)
        ..lineTo(0, y)
        ..lineTo(tail + 1, y + 8)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.color != color || old.tail != tail || old.radius != radius;
}
