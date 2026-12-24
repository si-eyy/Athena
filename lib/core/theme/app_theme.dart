import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(AthenaTokens.light, Brightness.light);

  /// Derived from the light tokens. TODO(design): confirm, no dark frames.
  static ThemeData dark() => _build(AthenaTokens.dark, Brightness.dark);

  static ThemeData _build(AthenaTokens t, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: t.primary,
      brightness: brightness,
    ).copyWith(primary: t.primary, surface: t.card, onSurface: t.onCard);

    final base = TextTheme(
      headlineMedium: AppTextStyles.bigAmount,
      headlineSmall: AppTextStyles.screenTitle,
      titleLarge: AppTextStyles.screenTitle,
      titleMedium: AppTextStyles.cardTitle,
      titleSmall: AppTextStyles.mediumAmount,
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.caption,
      labelLarge: AppTextStyles.button,
      labelSmall: AppTextStyles.label,
    ).apply(bodyColor: t.onCard, displayColor: t.onCard);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.pageBottom,
      textTheme: base,
      fontFamily: kFontFamily,
      fontFamilyFallback: kFontFallback,
      // Navy like the cards; the default dark dialog is grey.
      dialogTheme: brightness == Brightness.dark
          ? DialogThemeData(backgroundColor: t.card)
          : null,
      extensions: [t],
    );
  }
}
