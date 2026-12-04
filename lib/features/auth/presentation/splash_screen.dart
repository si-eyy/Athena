import 'dart:async';

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// White screen with the app icon, about 1.5 seconds, then the router sends
/// the user on by session state. TODO(design): use the real app icon.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) ref.read(sessionProvider.notifier).finishLaunch();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.card,
      body: Center(
        child: Container(
          width: AppSizes.splashIcon,
          height: AppSizes.splashIcon,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: t.primary,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: const AthenaImage(art: AthenaArt.wave),
        ),
      ),
    );
  }
}
