import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'dart:async';

import 'package:athena/core/router/session.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// White screen with the app icon, about 1.5 seconds, then the router sends
/// the user on by session state.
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
    // Figma "Logo": the 116 px app icon with 15 px corners, centered on
    // white. It springs in while the session loads.
    return Scaffold(
      backgroundColor: context.pick(Colors.white, AppColors.darkBottom),
      body: Center(
        child: EntranceMotion(
          fromScale: 0.82,
          offsetY: 0,
          curve: Motion.spring,
          duration: const Duration(milliseconds: 640),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.asset(
              kSplashIconAsset,
              width: 116,
              height: 116,
              fit: BoxFit.cover,
              semanticLabel: AppStrings.appLogo,
              errorBuilder: (context, error, stack) =>
                  const SizedBox.square(dimension: 116),
            ),
          ),
        ),
      ),
    );
  }
}

const String kSplashIconAsset = 'assets/brand/splash_icon.png';
