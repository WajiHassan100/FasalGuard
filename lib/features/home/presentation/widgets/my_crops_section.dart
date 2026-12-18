import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../crop_doctor/domain/crop_status.dart';
import '../../../crop_doctor/domain/scan_record.dart';
import '../../../diseases/domain/disease.dart';
import '../../../profile/domain/crop_type.dart';

/// Horizontal strip of cards for the farmer's active crops with derived scan status.
class MyCropsStrip extends StatelessWidget {
  const MyCropsStrip({
    super.key,
    required this.cropIds,
    this.cropStatuses = const <String, CropStatus>{},
    this.diseasesById = const <String, Disease>{},
    this.activeLanguage = AppLanguage.english,
    this.onCropTap,
  });

  final List<String> cropIds;
  final Map<String, CropStatus> cropStatuses;
  final Map<String, Disease> diseasesById;
  final AppLanguage activeLanguage;
  final void Function(String cropId, ScanRecord? latestScan)? onCropTap;

  (String, IconData) _cropInfo(String cropId, AppLocalizations l10n) {
    final type = CropType.fromId(cropId);
    return switch (type) {
      CropType.wheat => (l10n.cropWheat, Icons.grass_rounded),
      CropType.rice => (l10n.cropRice, Icons.spa_rounded),
      CropType.cotton => (l10n.cropCotton, Icons.filter_vintage_rounded),
      CropType.sugarcane => (l10n.cropSugarcane, Icons.forest_rounded),
      CropType.maize => (l10n.cropMaize, Icons.eco_rounded),
      null => (cropId, Icons.eco_outlined),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cropIds.length; i++) ...[
              Builder(
                builder: (context) {
                  final cropId = cropIds[i];
                  final (label, icon) = _cropInfo(cropId, l10n);
                  final status = cropStatuses[cropId];
                  final latestScan = status?.latestScan;
                  final (
                    badgeBg,
                    badgeBorder,
                    badgeFg,
                    badgeIcon,
                    badgeText,
                  ) = _statusBadgeStyle(
                    status: status,
                    l10n: l10n,
                  );

                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 152,
                      maxWidth: 210,
                    ),
                    child: AppCard(
                      key: ValueKey('home_crop_card_$cropId'),
                      padding: const EdgeInsets.all(AppTokens.spaceMd),
                      onTap: onCropTap == null
                          ? null
                          : () => onCropTap!(cropId, latestScan),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              icon,
                              color: AppColors.primaryDark,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            label,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(
                                AppTokens.chipRadius,
                              ),
                              border: Border.all(color: badgeBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  badgeIcon,
                                  size: 14,
                                  color: badgeFg,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    badgeText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontSize: 13,
                                      color: badgeFg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (i < cropIds.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      ),
    );
  }

  (Color, Color, Color, IconData, String) _statusBadgeStyle({
    required CropStatus? status,
    required AppLocalizations l10n,
  }) {
    if (status == null || status.state == CropHealthState.none) {
      return (
        AppColors.surfaceTint,
        AppColors.border,
        AppColors.textSecondary,
        Icons.document_scanner_outlined,
        l10n.noScansYet,
      );
    }

    switch (status.state) {
      case CropHealthState.none:
        return (
          AppColors.surfaceTint,
          AppColors.border,
          AppColors.textSecondary,
          Icons.document_scanner_outlined,
          l10n.noScansYet,
        );
      case CropHealthState.healthy:
        return (
          AppColors.primarySoft,
          AppColors.primary.withValues(alpha: 0.4),
          AppColors.primaryDark,
          Icons.check_circle_rounded,
          l10n.homeCropStatusHealthy,
        );
      case CropHealthState.needsAttention:
        final diseaseId = status.latestScan?.diseaseId;
        final diseaseName = diseaseId != null && diseasesById.containsKey(diseaseId)
            ? diseasesById[diseaseId]!.names.resolve(activeLanguage)
            : l10n.cropDoctorOutcomeDiseased;
        return (
          AppColors.warningSoft,
          AppColors.warningRed.withValues(alpha: 0.45),
          AppColors.warningText,
          Icons.warning_amber_rounded,
          l10n.homeCropStatusNeedsAttention(diseaseName),
        );
      case CropHealthState.unsure:
        return (
          AppColors.accentSoft,
          AppColors.accent.withValues(alpha: 0.65),
          AppColors.soilBrown,
          Icons.help_outline_rounded,
          l10n.cropDoctorOutcomeNotSure,
        );
    }
  }
}
