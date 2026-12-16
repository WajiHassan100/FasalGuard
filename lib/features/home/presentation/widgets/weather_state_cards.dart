import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../weather/domain/weather_unavailable.dart';

/// Simple skeleton placeholders shown while live weather loads.
class WeatherLoadingSkeleton extends StatelessWidget {
  const WeatherLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 196,
          decoration: BoxDecoration(
            color: AppColors.surfaceTint,
            borderRadius: BorderRadius.circular(AppTokens.cardRadius),
          ),
          padding: const EdgeInsets.all(AppTokens.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBox(width: 120, height: 26),
              const SizedBox(height: 16),
              _SkeletonBox(width: 140, height: 48),
              const Spacer(),
              _SkeletonBox(width: double.infinity, height: 38),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceSm + 4),
        _SkeletonBox(width: double.infinity, height: 52, radius: 16),
        const SizedBox(height: AppTokens.spaceLg),
        Row(
          children: [
            Expanded(child: _SkeletonBox(width: 84, height: 120, radius: 18)),
            const SizedBox(width: 10),
            Expanded(child: _SkeletonBox(width: 84, height: 120, radius: 18)),
            const SizedBox(width: 10),
            Expanded(child: _SkeletonBox(width: 84, height: 120, radius: 18)),
            const SizedBox(width: 10),
            Expanded(child: _SkeletonBox(width: 84, height: 120, radius: 18)),
          ],
        ),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    this.radius = 12,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Honest error state shown when weather is unreachable and no fresh cache exists.
class WeatherErrorCard extends StatelessWidget {
  const WeatherErrorCard({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isTimeout =
        error is WeatherUnavailable &&
        (error as WeatherUnavailable).reason == WeatherErrorReason.timeout;

    return AppCard(
      borderColor: AppColors.warningRed.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(AppTokens.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.warningSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.warningRed,
                  size: 26,
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Text(
                  isTimeout
                      ? l10n.weatherTimeoutTitle
                      : l10n.weatherUnavailableTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          PrimaryButton(
            label: l10n.retryLabel,
            icon: Icons.refresh_rounded,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
