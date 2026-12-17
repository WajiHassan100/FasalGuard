import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../mandi_formatters.dart';

/// Compact directional badge displaying daily percentage price movement.
class MandiChangeBadge extends StatelessWidget {
  const MandiChangeBadge({super.key, required this.changePct});

  final double changePct;

  @override
  Widget build(BuildContext context) {
    final isUp = changePct > 0.05;
    final isDown = changePct < -0.05;

    final Color bg;
    final Color fg;
    final IconData icon;

    if (isUp) {
      bg = AppColors.primarySoft;
      fg = AppColors.primaryDark;
      icon = Icons.trending_up_rounded;
    } else if (isDown) {
      bg = AppColors.warningSoft;
      fg = AppColors.warningText;
      icon = Icons.trending_down_rounded;
    } else {
      bg = AppColors.surfaceTint;
      fg = AppColors.textMuted;
      icon = Icons.trending_flat_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSm,
        vertical: AppTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: AppTokens.spaceXs),
          Text(
            MandiFormatters.formatShortChangePct(changePct),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gold pill badge displayed whenever an in-memory simulated spike is active.
class SimulatedEventBadge extends StatelessWidget {
  const SimulatedEventBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('simulated_event_badge'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSm,
        vertical: AppTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppTokens.pillRadius),
        border: Border.all(color: AppColors.accent),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.bolt_rounded,
            size: 16,
            color: AppColors.soilBrown,
          ),
          const SizedBox(width: AppTokens.spaceXs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.soilBrown,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
