import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the app's own letters. The ones tests use by default are far
/// wider, so text that fits on a phone would not fit in the test.
Future<void> loadAppFonts() async {
  final loader = FontLoader('DMSans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/DMSans-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}
