import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../profile/domain/crop_type.dart';

/// Horizontal strip of cards for the farmer's active crops with neutral scan status.
class MyCropsStrip extends StatelessWidget {
  const MyCropsStrip({
    super.key,
    required this.cropIds,
  });

  final List<String> cropIds;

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
                  final (label, icon) = _cropInfo(cropIds[i], l10n);
                  return ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 148),
                    child: AppCard(
                      padding: const EdgeInsets.all(AppTokens.spaceMd),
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
                              color: AppColors.surfaceTint,
                              borderRadius: BorderRadius.circular(
                                AppTokens.chipRadius,
                              ),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.document_scanner_outlined,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.noScansYet,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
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
}
