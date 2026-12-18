import 'package:flutter/material.dart';

import '../../core/data/data_origin.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/weather/domain/karachi_time.dart';

/// Shared origin strip/badge communicating whether catalogue or mandi data is
/// Live from Firestore, served from an Offline copy, or using the Bundled demo
/// fallback.
class DataOriginBadge extends StatelessWidget {
  const DataOriginBadge({
    super.key,
    required this.origin,
  });

  final DataOrigin origin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final timeText = origin.updatedAt != null
        ? KarachiTime.formatWallClock12h(origin.updatedAt!)
        : '--';

    final (
      Color bg,
      Color border,
      Color fg,
      IconData icon,
      String text,
    ) = switch (origin.type) {
      DataOriginType.live => (
          AppColors.primarySoft,
          AppColors.primary.withValues(alpha: 0.35),
          AppColors.primaryDark,
          Icons.cloud_done_outlined,
          l10n.dataOriginLive(timeText),
        ),
      DataOriginType.cached => (
          AppColors.accentSoft,
          AppColors.accent.withValues(alpha: 0.55),
          AppColors.soilBrown,
          Icons.cloud_off_outlined,
          l10n.dataOriginCached(timeText),
        ),
      DataOriginType.bundledFallback => (
          AppColors.soilSoft,
          AppColors.border,
          AppColors.soilBrown,
          Icons.inventory_2_outlined,
          l10n.dataOriginBundled,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSm + 2,
        vertical: AppTokens.spaceXs + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.chipRadius),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: AppTokens.spaceXs + 2),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
