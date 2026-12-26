import 'package:flutter/painting.dart';

/// Raw palette. Light values are exact from the Figma file "Athena BT"
/// (Home/Landing Page Private, node 144:3110), read on 2026-12-04.
/// Screens and components never read this directly: they read AthenaTokens.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF4A67A8);
  static const Color headerStart = Color(0xFF4A67A8);
  static const Color headerEnd = Color(0xFF5383A8);
  // Figma: #5B7ABB -> #9CE4BE at 80% opacity (Savings card). Stored
  // pre-blended over white so it looks the same on any background.
  static const Color ctaStart = Color(0xFF7C95C9);
  static const Color ctaEnd = Color(0xFFB0E9CB);

  /// The same blue to green on buttons with white text, deep enough to
  /// read it.
  static const Color buttonStart = primary;
  static const Color buttonEnd = Color(0xFF3F8570);
  static const Color pageBottom = Color(0xFFEAF0FA);

  /// Solid buttons ("Pay Now").
  static const Color navy = Color(0xFF1D3557);

  /// Main text on cards.
  static const Color ink = Color(0xFF1A1D20);
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  // Status
  static const Color success = Color(0xFF1B7F45);
  static const Color warning = Color(0xFFF5B921);
  static const Color danger = Color(0xFFD92D20);
  static const Color neutral = Color(0xFF8A95AB);
  static const Color successTint = Color(0xFFE7F5EE);
  static const Color warningTint = Color(0xFFFEF6E0);
  static const Color dangerTint = Color(0xFFFDECEC);
  static const Color neutralTint = Color(0xFFEEF1F6);

  // Neutrals (light)
  // Figma: black at 39% opacity, pre-blended over white.
  // TODO(design): 2.8:1 contrast on white, below the 4.5:1 WCAG AA
  // guideline for small text. Consider a darker grey.
  static const Color textMuted = Color(0xFF6B6B6B);
  static const Color border = Color(0xFFE5E9F0);
  static const Color track = Color(0xFFF0F2F5);
  static const Color socialFill = Color(0xFFF1F3F6);

  // Dark theme: the light palette's blues taken down to navy, with the
  // accents lightened so they still read on it. There are no dark frames in
  // Figma. TODO(design): confirm.
  static const Color darkAccent = Color(0xFF8FB0F0);
  static const Color darkCtaStart = Color(0xFF4A68AE);
  static const Color darkCtaEnd = Color(0xFF3F8570);
  static const Color darkSuccess = Color(0xFF34C58A);
  static const Color darkDanger = Color(0xFFFF8079);

  /// The foot of the page, a shade below [darkBottom].
  static const Color darkDeep = Color(0xFF0A1026);

  /// Outlines of fields and buttons, which must show without a fill.
  static const Color darkOutline = Color(0xFF6474A3);
  static const Color darkTop = Color(0xFF2C3F7A);
  static const Color darkBottom = Color(0xFF0E1530);
  static const Color darkHeaderStart = Color(0xFF2C3F7A);
  static const Color darkHeaderEnd = Color(0xFF4A6BB0);
  static const Color darkCard = Color(0xFF1C2542);
  static const Color darkText = Color(0xFFE8EEFB);
  static const Color darkMuted = Color(0xFF9AA8C7);
  static const Color darkBorder = Color(0xFF2C3860);
  static const Color darkInput = Color(0xFF222D4F);
  static const Color darkTrack = Color(0xFF2A3558);
  static const Color darkSuccessTint = Color(0xFF123D2C);
  static const Color darkWarningTint = Color(0xFF47381A);
  static const Color darkDangerTint = Color(0xFF4A1F25);
  static const Color darkNeutralTint = Color(0xFF2A3350);

  /// Category colors in sort order: Food & Dining, Bills & Utilities,
  /// Transportation, Education, Leisure, Shopping, Health.
  /// The same on every screen, and each 3:1 or more on a white card.
  static const List<Color> categories = [
    Color(0xFFE8692F),
    Color(0xFF3A86FF),
    Color(0xFF239F98),
    Color(0xFF8B5CF6),
    Color(0xFFE34A9A),
    Color(0xFF9A6B4A),
    Color(0xFF6B7280),
  ];
}
