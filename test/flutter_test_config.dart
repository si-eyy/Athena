import 'dart:async';

import 'package:athena/shared/widgets/motion.dart';

/// Runs before every test file. Endless animations (Athena floating) are
/// switched off so pumpAndSettle can finish.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Motion.loopsEnabled = false;
  await testMain();
}
