import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// True if the font's Unicode cmap (format 4 or 12) maps [codePoint].
bool hasGlyph(ByteData font, int codePoint) {
  final tables = font.getUint16(4);
  var cmap = -1;
  for (var i = 0; i < tables; i++) {
    final rec = 12 + 16 * i;
    if (String.fromCharCodes([
          for (var j = 0; j < 4; j++) font.getUint8(rec + j),
        ]) ==
        'cmap') {
      cmap = font.getUint32(rec + 8);
    }
  }
  expect(cmap, isNonNegative, reason: 'no cmap table');
  final subtables = font.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final sub = cmap + font.getUint32(cmap + 4 + 8 * i + 4);
    switch (font.getUint16(sub)) {
      case 4:
        final segX2 = font.getUint16(sub + 6);
        for (var s = 0; s < segX2; s += 2) {
          final end = font.getUint16(sub + 14 + s);
          final start = font.getUint16(sub + 16 + segX2 + s);
          if (start <= codePoint && codePoint <= end) return true;
        }
        return false;
      case 12:
        final groups = font.getUint32(sub + 12);
        for (var g = 0; g < groups; g++) {
          final start = font.getUint32(sub + 16 + 12 * g);
          final end = font.getUint32(sub + 20 + 12 * g);
          if (start <= codePoint && codePoint <= end) return true;
        }
        return false;
    }
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every AppTextStyles style falls back to the bundled Roboto', () {
    for (final style in [
      AppTextStyles.screenTitle,
      AppTextStyles.cardTitle,
      AppTextStyles.bigAmount,
      AppTextStyles.mediumAmount,
      AppTextStyles.label,
      AppTextStyles.body,
      AppTextStyles.bodyStrong,
      AppTextStyles.caption,
      AppTextStyles.button,
    ]) {
      expect(style.fontFamily, kFontFamily);
      expect(style.fontFamilyFallback, kFontFallback);
    }
  });

  test('the peso sign comes from the fallback, which has it', () async {
    const peso = 0x20B1;
    for (final w in ['Regular', 'Bold', 'ExtraBold']) {
      final dm = await rootBundle.load('assets/fonts/DMSans-$w.ttf');
      // If DM Sans ever gains the glyph, the fallback can go.
      expect(hasGlyph(dm, peso), isFalse, reason: 'DMSans-$w');
      expect(hasGlyph(dm, 0x41), isTrue, reason: 'DMSans-$w has A');
    }
    for (final w in ['Regular', 'Medium', 'Bold']) {
      final roboto = await rootBundle.load('assets/fonts/Roboto-$w.ttf');
      expect(hasGlyph(roboto, peso), isTrue, reason: 'Roboto-$w');
    }
  });

  test('DM Sans is the font for every theme text style', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final t = theme.textTheme;
      for (final style in [
        t.displayLarge,
        t.headlineMedium,
        t.titleLarge,
        t.titleMedium,
        t.bodyLarge,
        t.bodyMedium,
        t.bodySmall,
        t.labelLarge,
        t.labelSmall,
      ]) {
        expect(style?.fontFamily, kFontFamily);
        expect(style?.fontFamilyFallback, kFontFallback);
      }
    }
  });

  test('every DM Sans weight the app uses is bundled', () async {
    for (final w in [
      'Regular',
      'Italic',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
    ]) {
      final data = await rootBundle.load('assets/fonts/DMSans-$w.ttf');
      expect(data.lengthInBytes, greaterThan(10000), reason: w);
    }
  });
}
