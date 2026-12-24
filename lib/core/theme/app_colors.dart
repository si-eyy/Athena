import 'package:flutter/painting.dart';

/// Raw palette. Light values are exact from the Figma file "Athena BT"
/// (Home/Landing Page Private, node 144:3110), read on 2026-12-04.
/// Screens and components never read this directly: they read AthenaTokens.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF5B7ABB);
  static const Color headerStart = Color(0xFF5B7ABB);
  static const Color headerEnd = Color(0xFF8CBAD6);
  // Figma: #5B7ABB -> #9CE4BE at 80% opacity (Savings card). Stored
  // pre-blended over white so it looks the same on any background.
  static const Color ctaStart = Color(0xFF7C95C9);
  static const Color ctaEnd = Color(0xFFB0E9CB);
  static const Color pageBottom = Color(0xFFEAF0FA);

  /// Solid buttons ("Pay Now").
  static const Color navy = Color(0xFF1D3557);

  /// Main text on cards.
  static const Color ink = Color(0xFF1A1D20);
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  // Status
  static const Color success = Color(0xFF27AE60);
  static const Color warning = Color(0xFFF5B921);
  static const Color danger = Color(0xFFF93E35);
  static const Color neutral = Color(0xFF8A95AB);
  static const Color successTint = Color(0xFFE7F5EE);
  static const Color warningTint = Color(0xFFFEF6E0);
  static const Color dangerTint = Color(0xFFFDECEC);
  static const Color neutralTint = Color(0xFFEEF1F6);

  // Neutrals (light)
  // Figma: black at 39% opacity, pre-blended over white.
  // TODO(design): 2.8:1 contrast on white, below the 4.5:1 WCAG AA
  // guideline for small text. Consider a darker grey.
  static const Color textMuted = Color(0xFF9C9C9C);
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
  static const List<Color> categories = [
    Color(0xFFFF6B35),
    Color(0xFF4A9BE8),
    Color(0xFF27AE60),
    Color(0xFF9B59B6),
    Color(0xFFFF6B9D),
    Color(0xFFF4C430),
    Color(0xFF95A5A6),
  ];
}
