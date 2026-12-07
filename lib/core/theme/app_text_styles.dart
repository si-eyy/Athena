import 'package:flutter/painting.dart';

/// DM Sans, bundled in assets/fonts and declared in pubspec.yaml (weights
/// 400, 500, 600, 700, 800 and italic). AppTheme sets it as the theme font,
/// so every Text in the app uses it, including Material's own widgets.
const String kFontFamily = 'DMSans';

/// Used only for characters DM Sans does not have, mainly the peso sign
/// ₱, so it looks the same on every device instead of borrowing whatever
/// the system font is. Bundled Roboto (Flutter's own font).
const List<String> kFontFallback = ['RobotoFallback'];

/// Type scale. Styles carry no color: components apply a token color.
abstract final class AppTextStyles {
  static const TextStyle screenTitle = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
  );
  static const TextStyle cardTitle = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.25,
  );
  static const TextStyle bigAmount = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.1,
  );
  static const TextStyle mediumAmount = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.15,
  );

  /// Small caps style label such as TOTAL BALANCE. Pass upper-case text.
  static const TextStyle label = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    height: 1.2,
  );
  static const TextStyle body = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.35,
  );
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.35,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.3,
  );
  static const TextStyle button = TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
  );
}
