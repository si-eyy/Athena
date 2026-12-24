import 'package:athena/core/theme/app_colors.dart';
import 'package:flutter/widgets.dart';

abstract final class AppShadows {
  /// Lifts the white container that marks the chosen section: the period
  /// tabs, My / Our spending, and the current tab in the bottom bar.
  static final List<BoxShadow> selected = [
    BoxShadow(
      color: AppColors.navy.withValues(alpha: 0.24),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  /// Lifts a whole button off the page.
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 4)),
  ];
}
