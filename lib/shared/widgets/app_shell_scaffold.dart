import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_colors.dart';

/// Persistent 5-tab Material 3 navigation shell with restyled Emerald mic FAB.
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
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.primarySoft, width: 2),
              ),
              child: const Icon(Icons.mic_rounded, size: 28),
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border.withValues(alpha: 0.6)),
          ),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onDestinationSelected,
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.primarySoft,
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined, color: AppColors.textMuted),
              selectedIcon: const Icon(
                Icons.home_rounded,
                color: AppColors.primary,
              ),
              label: l10n.navHome,
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.biotech_outlined,
                color: AppColors.textMuted,
              ),
              selectedIcon: const Icon(
                Icons.biotech_rounded,
                color: AppColors.primary,
              ),
              label: l10n.navCropDoctor,
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.trending_up_rounded,
                color: AppColors.textMuted,
              ),
              selectedIcon: const Icon(
                Icons.trending_up_rounded,
                color: AppColors.primary,
              ),
              label: l10n.navMandi,
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.storefront_outlined,
                color: AppColors.textMuted,
              ),
              selectedIcon: const Icon(
                Icons.storefront_rounded,
                color: AppColors.primary,
              ),
              label: l10n.navStore,
            ),
            NavigationDestination(
              icon: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.textMuted,
              ),
              selectedIcon: const Icon(
                Icons.person_rounded,
                color: AppColors.primary,
              ),
              label: l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
