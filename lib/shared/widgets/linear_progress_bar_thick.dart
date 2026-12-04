import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// Progress bar. [fillBps] comes from the engine (already capped at 100%).
/// Pass [color] from `tokens.statusColor(status)` so the bar, amount, chip
/// and strip all agree.
class LinearProgressBarThick extends StatelessWidget {
  const LinearProgressBarThick({
    required this.fillBps,
    super.key,
    this.color,
    this.height = AppSizes.progressThick,
  });

  final int fillBps;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bps = fillBps < 0 ? 0 : (fillBps > kBpsFull ? kBpsFull : fillBps);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(color: t.track),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: bps / kBpsFull,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color ?? t.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
