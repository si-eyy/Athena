import 'package:athena/features/profile/application/theme_mode.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/shared/widgets/top_bar_tint.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AthenaApp extends ConsumerWidget {
  const AthenaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Athena BT',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      // The clock and battery colour on screens without a header (auth, onboarding,
      // chat). Screens with a blue header set their own with TopBarTint.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: TopBarTint.onPage(context),
        // Text follows the phone's setting up to twice its usual size.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 2,
          child: child!,
        ),
      ),
    );
  }
}
