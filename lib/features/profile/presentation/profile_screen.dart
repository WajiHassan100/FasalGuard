import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/app_version_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../admin/presentation/admin_providers.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../notifications/presentation/notification_inbox_provider.dart';
import '../../voice/presentation/widgets/voice_sheets.dart';
import '../domain/crop_type.dart';
import '../domain/farm_profile.dart';
import '../domain/pakistan_cities.dart';
import 'farm_profile_provider.dart';
import 'widgets/edit_farm_profile_sheet.dart';
import 'widgets/farm_profile_form_fields.dart';
import 'widgets/plan_comparison_card.dart';

/// Screen 14: Farmer Profile, editable farm profile, Free vs Pro comparison,
/// quick settings links, About Data link, and package version footer.
///
/// Privacy rule: never renders phone numbers or email addresses.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _languageDisplayLabel(AppLanguage language, AppLocalizations l10n) {
    return switch (language) {
      AppLanguage.english => l10n.langEnglish,
      AppLanguage.urdu => l10n.langUrdu,
      AppLanguage.romanUrdu => l10n.langRomanUrdu,
    };
  }

  Future<void> _openEditProfile(
    BuildContext context,
    FarmProfile? currentProfile,
  ) async {
    final l10n = context.l10n;
    final saved = await showEditFarmProfileSheet(
      context,
      initialProfile: currentProfile,
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.profileSavedSnack)));
    }
  }

  Future<void> _showLanguageSwitcherSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.cardRadius),
        ),
      ),
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final l10n = ctx.l10n;
            final theme = Theme.of(ctx);
            final currentLang = sheetRef.watch(localeControllerProvider);

            final options = <(AppLanguage, String, String)>[
              (AppLanguage.urdu, l10n.langUrdu, l10n.langUrduHint),
              (
                AppLanguage.romanUrdu,
                l10n.langRomanUrdu,
                l10n.langRomanUrduHint,
              ),
              (AppLanguage.english, l10n.langEnglish, l10n.langEnglishHint),
            ];

            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceLg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.profileLanguageTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    for (final (lang, title, subtitle) in options) ...[
                      AppCard(
                        key: ValueKey('profile_lang_opt_${lang.storageCode}'),
                        borderColor: currentLang == lang
                            ? AppColors.primary
                            : AppColors.border,
                        backgroundColor: currentLang == lang
                            ? AppColors.primarySoft
                            : AppColors.card,
                        onTap: () async {
                          await sheetRef
                              .read(localeControllerProvider.notifier)
                              .setLanguage(lang);
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                          }
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: currentLang == lang
                                              ? AppColors.primaryDark
                                              : AppColors.textPrimary,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (currentLang == lang)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lang = ref.watch(localeControllerProvider);
    final profile = ref.watch(farmProfileProvider);
    final account = ref.watch(authAccountStateProvider);
    final isAdmin = ref.watch(isAdminProvider).asData?.value ?? false;
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final versionAsync = ref.watch(appVersionProvider);

    final farmerName =
        (profile != null && profile.fullName.trim().isNotEmpty)
        ? profile.fullName.trim()
        : l10n.profileDefaultFarmerName;
    final avatarInitial = farmerName.characters.first.toUpperCase();
    final city = PakistanCities.findById(profile?.cityId);
    final cityName = city?.localizedName(lang);
    final acresText = (profile != null && profile.landAcres > 0)
        ? l10n.profileAcresValue(
            FarmProfileFormHelper.formatAcres(profile.landAcres),
          )
        : null;
    final subtitleParts = [
      if (cityName != null && cityName.isNotEmpty) cityName,
      ?acresText,
    ];
    final versionInfo =
        versionAsync.asData?.value ?? AppVersionInfo.fallback;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.shell(title: l10n.farmerProfileTitle),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            96,
          ),
          children: [
            // 1. Header Card (Name, City/Acres, Language Chip — never shows phone/email)
            AppCard(
              key: const ValueKey('profile_header_card'),
              variant: AppCardVariant.gradient,
              elevation: AppElevationLevel.low,
              borderColor: AppColors.primary.withValues(alpha: 0.25),
              gradient: const LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [AppColors.card, AppColors.primaryTint],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primarySoft,
                          child: Text(
                            avatarInitial,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              farmerName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (subtitleParts.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitleParts.join(' • '),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ActionChip(
                      key: const ValueKey('profile_header_language_chip'),
                      avatar: const Icon(
                        Icons.translate_rounded,
                        size: 16,
                        color: AppColors.primaryDark,
                      ),
                      backgroundColor: AppColors.primarySoft,
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                      label: Text(
                        _languageDisplayLabel(lang, l10n),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => _showLanguageSwitcherSheet(context, ref),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceLg),

            // 2. Farm Profile Card (view + edit or empty state)
            SectionHeader(title: l10n.profileFarmSectionTitle),
            const SizedBox(height: AppTokens.spaceSm),
            if (profile == null)
              EmptyStateCard(
                key: const ValueKey('profile_farm_empty_card'),
                icon: Icons.agriculture_outlined,
                title: l10n.profileEmptyTitle,
                subtitle: l10n.profileEmptySubtitle,
                actionKey: const ValueKey('profile_add_farm_btn'),
                actionLabel: l10n.profileAddProfileCta,
                onAction: () => _openEditProfile(context, null),
              )
            else
              AppCard(
                key: const ValueKey('profile_farm_card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileDetailRow(
                      icon: Icons.location_city_outlined,
                      label: l10n.cityLabel,
                      value: cityName ?? '-',
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    _ProfileDetailRow(
                      icon: Icons.landscape_outlined,
                      label: l10n.landSizeLabel,
                      value: acresText ?? '-',
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.eco_outlined,
                            size: 18,
                            color: AppColors.soilBrown,
                          ),
                        ),
                        const SizedBox(width: AppTokens.spaceSm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.cropsLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppTokens.spaceXs),
                              if (profile.crops.isEmpty)
                                Text(
                                  '-',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                )
                              else
                                Wrap(
                                  spacing: AppTokens.spaceXs,
                                  runSpacing: AppTokens.spaceXs,
                                  children: [
                                    for (final cropId in profile.crops)
                                      _CropPill(
                                        label: _resolvedCropName(
                                          cropId,
                                          l10n,
                                          lang,
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    SecondaryButton(
                      key: const ValueKey('profile_edit_farm_btn'),
                      icon: Icons.edit_outlined,
                      label: l10n.profileEditProfileCta,
                      onPressed: () => _openEditProfile(context, profile),
                    ),
                  ],
                ),
              ),

            // 3. Plan Card (Free vs Pro comparison & Demo Pro toggle)
            const SizedBox(height: AppTokens.spaceLg),
            const PlanComparisonSection(),

            const SizedBox(height: AppTokens.spaceLg),

            // 4. Quick Links Card
            SectionHeader(title: l10n.profileQuickLinksTitle),
            const SizedBox(height: AppTokens.spaceSm),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _QuickLinkTile(
                    key: const ValueKey('profile_account_card'),
                    icon: account.isGoogleLinked
                        ? Icons.verified_user_rounded
                        : Icons.account_circle_outlined,
                    iconBg: account.isGoogleLinked
                        ? AppColors.primarySoft
                        : AppColors.accentSoft,
                    iconColor: account.isGoogleLinked
                        ? AppColors.primary
                        : AppColors.soilBrown,
                    title: l10n.profileAccountCardTitle,
                    subtitle: account.isGoogleLinked
                        ? l10n.profileAccountStatusGoogle
                        : l10n.profileAccountStatusAnonymous,
                    onTap: () => context.push(AppRoutes.account),
                  ),
                  const Divider(height: 1),
                  _QuickLinkTile(
                    key: const ValueKey('profile_notifications_card'),
                    icon: Icons.notifications_outlined,
                    iconBg: AppColors.primarySoft,
                    iconColor: AppColors.primary,
                    title: l10n.profileNotificationsTitle,
                    subtitle: l10n.profileNotificationsSubtitle,
                    trailingExtra: unreadCount > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warningRed,
                              borderRadius: BorderRadius.circular(
                                AppTokens.pillRadius,
                              ),
                            ),
                            child: Text(
                              '$unreadCount',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        : null,
                    onTap: () => context.push(AppRoutes.notifications),
                  ),
                  const Divider(height: 1),
                  _QuickLinkTile(
                    key: const ValueKey('profile_voice_settings_tile'),
                    icon: Icons.record_voice_over_outlined,
                    iconBg: AppColors.primarySoft,
                    iconColor: AppColors.primary,
                    title: l10n.profileVoiceSettingsTitle,
                    subtitle: l10n.profileVoiceSettingsSubtitle,
                    onTap: () => showVoiceSettingsSheet(context),
                  ),
                  const Divider(height: 1),
                  _QuickLinkTile(
                    key: const ValueKey('profile_language_tile'),
                    icon: Icons.translate_rounded,
                    iconBg: AppColors.primarySoft,
                    iconColor: AppColors.primary,
                    title: l10n.profileLanguageTitle,
                    subtitle: _languageDisplayLabel(lang, l10n),
                    onTap: () => _showLanguageSwitcherSheet(context, ref),
                  ),
                  const Divider(height: 1),
                  _QuickLinkTile(
                    key: const ValueKey('profile_about_data_tile'),
                    icon: Icons.info_outline_rounded,
                    iconBg: AppColors.accentSoft,
                    iconColor: AppColors.soilBrown,
                    title: l10n.profileAboutDataTitle,
                    subtitle: l10n.profileAboutDataSubtitle,
                    onTap: () => context.push(AppRoutes.aboutData),
                  ),
                  if (isAdmin) ...[
                    const Divider(height: 1),
                    _QuickLinkTile(
                      key: const ValueKey('profile_admin_tools_tile'),
                      icon: Icons.admin_panel_settings_outlined,
                      iconBg: AppColors.primarySoft,
                      iconColor: AppColors.primary,
                      title: l10n.homeAdminToolsTitle,
                      subtitle: l10n.homeAdminToolsSubtitle,
                      onTap: () => context.push(AppRoutes.admin),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppTokens.spaceLg),

            // 5. Version & Build Footer
            Center(
              child: Text(
                key: const ValueKey('profile_version_footer'),
                l10n.profileVersionFooter(
                  versionInfo.versionName,
                  versionInfo.buildNumber,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _resolvedCropName(
    String cropId,
    AppLocalizations l10n,
    AppLanguage lang,
  ) {
    final crop = CropType.fromId(cropId);
    if (crop != null) {
      return FarmProfileFormHelper.cropLabel(crop, l10n);
    }
    return MandiFormatters.fallbackCropName(cropId, l10n, lang);
  }
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.soilBrown),
        const SizedBox(width: AppTokens.spaceSm),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CropPill extends StatelessWidget {
  const _CropPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppTokens.chipRadius),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingExtra,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailingExtra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppTokens.touchTargetMin,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm + 4,
          ),
          child: Row(
            children: [
              IconBadge(
                icon: icon,
                color: iconColor,
                backgroundColor: iconBg,
                size: IconBadgeSize.md,
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingExtra != null) ...[
                const SizedBox(width: AppTokens.spaceSm),
                trailingExtra!,
              ],
              const SizedBox(width: AppTokens.spaceXs),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
