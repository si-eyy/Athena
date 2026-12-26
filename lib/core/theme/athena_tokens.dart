import 'dart:math' as math;

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Semantic design tokens, resolved per theme. Components read these.
class AthenaTokens extends ThemeExtension<AthenaTokens> {
  const AthenaTokens({
    required this.primary,
    required this.pageTop,
    required this.pageBottom,
    required this.headerGradient,
    required this.ctaGradient,
    required this.onGradient,
    required this.card,
    required this.onCard,
    required this.textMuted,
    required this.border,
    required this.inputFill,
    required this.glassFill,
    required this.glassBorder,
    required this.navy,
    required this.black,
    required this.success,
    required this.warning,
    required this.danger,
    required this.neutral,
    required this.successTint,
    required this.warningTint,
    required this.dangerTint,
    required this.neutralTint,
    required this.socialFill,
    required this.track,
    required this.categoryColors,
    required this.cardShadow,
  });

  final Color primary;
  final Color pageTop;
  final Color pageBottom;
  final Gradient headerGradient;
  final Gradient ctaGradient;

  /// Text and icons that sit on a gradient.
  final Color onGradient;
  final Color card;
  final Color onCard;
  final Color textMuted;
  final Color border;
  final Color inputFill;
  final Color glassFill;
  final Color glassBorder;
  final Color navy;
  final Color black;
  final Color success;
  final Color warning;
  final Color danger;
  final Color neutral;
  final Color successTint;
  final Color warningTint;
  final Color dangerTint;
  final Color neutralTint;
  final Color socialFill;
  final Color track;
  final List<Color> categoryColors;
  final List<BoxShadow> cardShadow;

  static const LinearGradient _cta = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [AppColors.buttonStart, AppColors.buttonEnd],
  );

  static const AthenaTokens light = AthenaTokens(
    primary: AppColors.primary,
    pageTop: AppColors.headerStart,
    pageBottom: AppColors.pageBottom,
    headerGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.headerStart, AppColors.headerEnd],
    ),
    ctaGradient: _cta,
    onGradient: AppColors.white,
    card: AppColors.white,
    onCard: AppColors.ink,
    textMuted: AppColors.textMuted,
    border: AppColors.border,
    inputFill: AppColors.white,
    glassFill: Color(0x33FFFFFF),
    glassBorder: Color(0x4DFFFFFF),
    navy: AppColors.navy,
    black: AppColors.black,
    success: AppColors.success,
    warning: AppColors.warning,
    danger: AppColors.danger,
    neutral: AppColors.neutral,
    successTint: AppColors.successTint,
    warningTint: AppColors.warningTint,
    dangerTint: AppColors.dangerTint,
    neutralTint: AppColors.neutralTint,
    socialFill: AppColors.socialFill,
    track: AppColors.track,
    categoryColors: AppColors.categories,
    cardShadow: [
      BoxShadow(color: Color(0x141E2A4A), blurRadius: 16, offset: Offset(0, 4)),
    ],
  );

  /// Derived from the light tokens. TODO(design): confirm, no dark frames.
  static const AthenaTokens dark = AthenaTokens(
    primary: AppColors.darkAccent,
    pageTop: AppColors.darkTop,
    pageBottom: AppColors.darkBottom,
    headerGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.darkHeaderStart, AppColors.darkHeaderEnd],
    ),
    ctaGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [AppColors.darkCtaStart, AppColors.darkCtaEnd],
    ),
    onGradient: AppColors.white,
    card: AppColors.darkCard,
    onCard: AppColors.darkText,
    textMuted: AppColors.darkMuted,
    border: AppColors.darkBorder,
    inputFill: AppColors.darkInput,
    glassFill: Color(0x1AFFFFFF),
    glassBorder: Color(0x33FFFFFF),
    navy: AppColors.darkText,
    black: AppColors.black,
    success: AppColors.darkSuccess,
    warning: AppColors.warning,
    danger: AppColors.darkDanger,
    neutral: AppColors.darkMuted,
    successTint: AppColors.darkSuccessTint,
    warningTint: AppColors.darkWarningTint,
    dangerTint: AppColors.darkDangerTint,
    neutralTint: AppColors.darkNeutralTint,
    socialFill: AppColors.darkInput,
    track: AppColors.darkTrack,
    categoryColors: AppColors.categories,
    cardShadow: [],
  );

  /// Foreground color for a budget status: amount text, bar fill, dot.
  Color statusColor(BudgetStatus s) {
    switch (s) {
      case BudgetStatus.noBudget:
        return neutral;
      case BudgetStatus.onTrack:
        return success;
      case BudgetStatus.gettingClose:
        return warning;
      case BudgetStatus.overspending:
        return danger;
    }
  }

  /// Background tint for a budget status: chip, alert strip.
  Color statusTint(BudgetStatus s) {
    switch (s) {
      case BudgetStatus.noBudget:
        return neutralTint;
      case BudgetStatus.onTrack:
        return successTint;
      case BudgetStatus.gettingClose:
        return warningTint;
      case BudgetStatus.overspending:
        return dangerTint;
    }
  }

  /// Color for the Nth category (sort order). Wraps if there are more.
  Color categoryColor(int index) =>
      categoryColors[index % categoryColors.length];

  @override
  AthenaTokens copyWith({Color? primary}) => AthenaTokens(
    primary: primary ?? this.primary,
    pageTop: pageTop,
    pageBottom: pageBottom,
    headerGradient: headerGradient,
    ctaGradient: ctaGradient,
    onGradient: onGradient,
    card: card,
    onCard: onCard,
    textMuted: textMuted,
    border: border,
    inputFill: inputFill,
    glassFill: glassFill,
    glassBorder: glassBorder,
    navy: navy,
    black: black,
    success: success,
    warning: warning,
    danger: danger,
    neutral: neutral,
    successTint: successTint,
    warningTint: warningTint,
    dangerTint: dangerTint,
    neutralTint: neutralTint,
    socialFill: socialFill,
    track: track,
    categoryColors: categoryColors,
    cardShadow: cardShadow,
  );

  @override
  AthenaTokens lerp(ThemeExtension<AthenaTokens>? other, double t) {
    if (other is! AthenaTokens) return this;
    return t < 0.5 ? this : other;
  }
}

extension AthenaThemeContext on BuildContext {
  AthenaTokens get tokens => Theme.of(this).extension<AthenaTokens>()!;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// A Figma colour and its dark mode partner. Only colours change between
  /// the modes; every size and position is shared.
  Color pick(Color light, Color dark) => isDark ? dark : light;

  /// Figma's "black at [alpha]" (0-255) for text and icons. In dark mode it
  /// is the light text colour, never fainter than 66% so it stays readable.
  Color fade(int alpha) => isDark
      ? AppColors.darkText.withAlpha(math.max(alpha, 0xA8))
      : Color(alpha << 24);
}
