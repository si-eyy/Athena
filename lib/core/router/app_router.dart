import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/presentation/athena_chat_screen.dart';
import 'package:athena/features/auth/presentation/forgot_password_screen.dart';
import 'package:athena/features/auth/presentation/sign_in_screen.dart';
import 'package:athena/features/auth/presentation/sign_up_screen.dart';
import 'package:athena/features/auth/presentation/splash_screen.dart';
import 'package:athena/features/auth/presentation/verify_email_screen.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/onboarding/presentation/onboarding_screen.dart';
import 'package:athena/features/profile/presentation/profile_screen.dart';
import 'package:athena/features/statistics/presentation/statistics_screen.dart';
import 'package:athena/features/wallet/presentation/wallet_screen.dart';
import 'package:athena/shared/widgets/app_shell.dart';
import 'package:athena/shared/widgets/tab_transition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const signUp = '/sign-up';
  static const signIn = '/sign-in';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';

  /// The screens a signed-out user may visit.
  static const authFlow = {signUp, signIn, verifyEmail, forgotPassword};

  static String verifyEmailFor(String email) =>
      Uri(path: verifyEmail, queryParameters: {'email': email}).toString();

  static String forgotPasswordFor(String email) => email.isEmpty
      ? forgotPassword
      : Uri(path: forgotPassword, queryParameters: {'email': email}).toString();
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const wallet = '/wallet';
  static const statistics = '/statistics';
  static const profile = '/profile';

  /// Athena's chat, over the tabs.
  static const athena = '/athena';
}

/// Pure redirect rules, so they can be tested without a widget tree.
///
/// - launching: only the splash screen
/// - signed out: only the auth screens (sign up, log in, verify, reset)
/// - needs onboarding: only onboarding
/// - ready: the app, and never the splash, sign up or onboarding again
String? redirectFor(AppSession session, String location) {
  switch (session) {
    case AppSession.launching:
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    case AppSession.signedOut:
      return AppRoutes.authFlow.contains(location) ? null : AppRoutes.signUp;
    case AppSession.needsOnboarding:
      return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
    case AppSession.ready:
      final gated =
          location == '/' ||
          location == AppRoutes.splash ||
          location == AppRoutes.onboarding ||
          AppRoutes.authFlow.contains(location);
      return gated ? AppRoutes.home : null;
  }
}

class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(Ref ref) {
    ref.listen<AppSession>(sessionProvider, (previous, next) {
      notifyListeners();
    });
  }
}

/// Cross-fades in, for the moments that are not a step deeper: the opening
/// giving way to the first screen, and arriving in the app.
CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      child: child,
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
    );

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _SessionRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(sessionProvider), state.matchedLocation),
    errorBuilder: (context, state) =>
        const Scaffold(body: Center(child: Text('Page not found'))),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        pageBuilder: (context, state) => _fadePage(state, const SignUpScreen()),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) =>
            SignInScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) =>
            VerifyEmailScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => ForgotPasswordScreen(
          initialEmail: state.uri.queryParameters['email'],
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) =>
            _fadePage(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: AppRoutes.athena,
        // Rises and fades in over the tabs.
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          child: const AthenaChatScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        ),
      ),
      StatefulShellRoute(
        pageBuilder: (context, state, shell) =>
            _fadePage(state, AppShell(navigationShell: shell)),
        navigatorContainerBuilder: (context, shell, children) =>
            TabTransition(index: shell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wallet,
                builder: (context, state) => const WalletScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.statistics,
                builder: (context, state) => const StatisticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
