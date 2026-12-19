import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Persistent 5-tab Material 3 navigation shell with pill-shaped bottom nav
/// and an integrated Emerald Voice Assistant mic FAB.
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
    context.push(AppRoutes.voice);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      body: navigationShell,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: showVoiceFab
          ? SizedBox(
              width: 60,
              height: 60,
              child: FloatingActionButton(
                key: const ValueKey('shell_voice_mic_fab'),
                onPressed: () => _onMicTap(context),
                tooltip: l10n.voiceAssistantLabel,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.primarySoft, width: 2.5),
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: AppColors.emeraldHeroGradient,
                    shape: BoxShape.circle,
                    boxShadow: AppTokens.elevationHigh,
                  ),
                  child: const Center(
                    child: Icon(Icons.mic_rounded, size: 28, color: Colors.white),
                  ),
                ),
              ),
            )
          : null,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceSmMd,
            AppTokens.spaceXs,
            AppTokens.spaceSmMd,
            AppTokens.spaceSm,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppTokens.cardRadiusLg + 4),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.7),
              ),
              boxShadow: AppTokens.elevationHigh,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.cardRadiusLg + 4),
              child: NavigationBarTheme(
                data: theme.navigationBarTheme.copyWith(
                  indicatorShape: const StadiumBorder(),
                  indicatorColor: AppColors.primarySoft,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                ),
                child: NavigationBar(
                  height: 68,
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onDestinationSelected,
                  backgroundColor: AppColors.card,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: AppColors.primarySoft,
                  indicatorShape: const StadiumBorder(),
                  elevation: 0,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(
                        Icons.home_outlined,
                        color: AppColors.textMuted,
                      ),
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
                        Icons.trending_up_outlined,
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
            ),
          ),
        ),
      ),
    );
  }
}
