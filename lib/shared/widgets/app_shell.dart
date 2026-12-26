import 'package:athena/core/router/app_router.dart';
import 'package:athena/features/tour/presentation/tour_layer.dart';
import 'package:athena/features/transactions/application/today.dart';
import 'package:athena/features/transactions/presentation/load_failed_card.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_ai_button.dart';
import 'package:athena/shared/widgets/athena_scaffold.dart';
import 'package:athena/shared/widgets/floating_nav_pill.dart';
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The four-tab shell: page background plus the floating nav pill and
/// Athena's chat button, with her tour over all of it. Each tab keeps its
/// own state and scroll position.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Order matches the router branches: Home, Wallet, Statistics, Profile.
  /// TODO(design): swap the icons for the SVG outline set.
  static const List<NavPillItem> items = [
    NavPillItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      label: AppStrings.navHome,
    ),
    NavPillItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: AppStrings.navWallet,
    ),
    NavPillItem(icon: Icons.bar_chart_rounded, label: AppStrings.navStatistics),
    NavPillItem(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: AppStrings.navProfile,
      spot: TourSpot.profileTab,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final page = AthenaScaffold(
      body: navigationShell,
      // The pill and Athena's button, centred together and the same height.
      floatingBottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Profile works without the money figures.
          LoadFailedCard(enabled: navigationShell.currentIndex != 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FloatingNavPill(
                  items: items,
                  selectedIndex: navigationShell.currentIndex,
                  onChanged: (i) => navigationShell.goBranch(
                    i,
                    initialLocation: i == navigationShell.currentIndex,
                  ),
                ),
              ),
              const SizedBox(width: AthenaAiButton.gap),
              TourMark(
                TourSpot.athenaAi,
                radius: AthenaAiButton.size / 2,
                child: AthenaAiButton(
                  onPressed: () => context.push(AppRoutes.athena),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return DayWatcher(
      child: SyncWatcher(
        child: Stack(
          children: [
            Positioned.fill(child: page),
            Positioned.fill(child: TourLayer(shell: navigationShell)),
          ],
        ),
      ),
    );
  }
}
