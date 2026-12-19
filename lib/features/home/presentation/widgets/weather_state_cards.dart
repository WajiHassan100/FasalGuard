import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/state_cards.dart';
import '../../../weather/domain/weather_unavailable.dart';

/// Shimmer skeleton placeholders matching the illustrated WeatherHero + 5-day strip.
class WeatherLoadingSkeleton extends StatelessWidget {
  const WeatherLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 214,
          decoration: BoxDecoration(
            color: AppColors.surfaceTint,
            borderRadius: BorderRadius.circular(AppTokens.cardRadiusLg),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          ),
          padding: const EdgeInsets.all(AppTokens.spaceLg),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerSkeletonBox(width: 132, height: 28, radius: 999),
              SizedBox(height: 16),
              ShimmerSkeletonBox(width: 148, height: 50, radius: 14),
              Spacer(),
              Row(
                children: [
                  Expanded(
                    child: ShimmerSkeletonBox(height: 36, radius: 999),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ShimmerSkeletonBox(height: 36, radius: 999),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ShimmerSkeletonBox(height: 36, radius: 999),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmMd),
        const ShimmerSkeletonBox(width: double.infinity, height: 56, radius: 16),
        const SizedBox(height: AppTokens.spaceLg),
        const Row(
          children: [
            Expanded(child: ShimmerSkeletonBox(height: 122, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerSkeletonBox(height: 122, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerSkeletonBox(height: 122, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: ShimmerSkeletonBox(height: 122, radius: 18)),
          ],
        ),
      ],
    );
  }
}

/// Calm neutral gradient error card shown when weather is unreachable without fresh cache.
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
    final isTimeout =
        error is WeatherUnavailable &&
        (error as WeatherUnavailable).reason == WeatherErrorReason.timeout;

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.warmCreamGradient,
        borderRadius: BorderRadius.circular(AppTokens.cardRadiusLg),
      ),
      child: ErrorStateCard(
        icon: Icons.cloud_off_rounded,
        message: isTimeout
            ? l10n.weatherTimeoutTitle
            : l10n.weatherUnavailableTitle,
        retryLabel: l10n.retryLabel,
        onRetry: onRetry,
      ),
    );
  }
}
