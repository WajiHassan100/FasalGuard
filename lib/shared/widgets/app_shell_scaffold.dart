import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_colors.dart';

/// Persistent 5-tab Material 3 navigation shell with floating voice mic button.
class AppShellScaffold extends StatelessWidget {
  const AppShellScaffold({
    super.key,
    required this.navigationShell,
    this.showVoiceFab = true,
  });

  final StatefulNavigationShell navigationShell;
  final bool showVoiceFab;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onMicTap(BuildContext context) {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.voiceComingSoon)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: navigationShell,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: showVoiceFab
          ? FloatingActionButton(
              key: const ValueKey('shell_voice_mic_fab'),
              onPressed: () => _onMicTap(context),
              tooltip: l10n.voiceAssistantLabel,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 4,
              child: const Icon(Icons.mic_rounded, size: 28),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.primarySoft,
        elevation: 8,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(
              Icons.home_rounded,
              color: AppColors.primaryDark,
            ),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.biotech_outlined),
            selectedIcon: const Icon(
              Icons.biotech_rounded,
              color: AppColors.primaryDark,
            ),
            label: l10n.navCropDoctor,
          ),
          NavigationDestination(
            icon: const Icon(Icons.trending_up_rounded),
            selectedIcon: const Icon(
              Icons.trending_up_rounded,
              color: AppColors.primaryDark,
            ),
            label: l10n.navMandi,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(
              Icons.storefront_rounded,
              color: AppColors.primaryDark,
            ),
            label: l10n.navStore,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(
              Icons.person_rounded,
              color: AppColors.primaryDark,
            ),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
