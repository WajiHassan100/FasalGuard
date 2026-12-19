import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/presentation/weather_date_formatter.dart';

/// Time-of-day buckets anchored to Asia/Karachi local hours.
enum GreetingPeriod { morning, afternoon, evening }

/// Resolves [instant] to morning (05–11), afternoon (12–16), or evening (17–04).
GreetingPeriod resolveGreetingPeriod(DateTime instant) {
  final hour = KarachiTime.wallClock(instant).hour;
  if (hour >= 5 && hour < 12) return GreetingPeriod.morning;
  if (hour >= 12 && hour < 17) return GreetingPeriod.afternoon;
  return GreetingPeriod.evening;
}

/// Flows from the status bar into the Weather Hero with time-of-day greeting,
/// city badge, Karachi date, notification bell, and Profile avatar.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.firstName,
    required this.cityName,
    required this.date,
    required this.now,
    required this.unreadNotifications,
    required this.activeLanguage,
    required this.onNotificationTap,
    required this.onAvatarTap,
    this.isAnonymousAccount = false,
  });

  final String firstName;
  final String cityName;
  final DateTime date;
  final DateTime now;
  final int unreadNotifications;
  final AppLanguage activeLanguage;
  final VoidCallback onNotificationTap;
  final VoidCallback onAvatarTap;
  final bool isAnonymousAccount;

  String _greetingText(AppLocalizations l10n) {
    final period = resolveGreetingPeriod(now);
    final trimmed = firstName.trim();
    if (trimmed.isEmpty) {
      return switch (period) {
        GreetingPeriod.morning => l10n.homeGreetingMorning,
        GreetingPeriod.afternoon => l10n.homeGreetingAfternoon,
        GreetingPeriod.evening => l10n.homeGreetingEvening,
      };
    }
    return switch (period) {
      GreetingPeriod.morning => l10n.homeGreetingMorningName(trimmed),
      GreetingPeriod.afternoon => l10n.homeGreetingAfternoonName(trimmed),
      GreetingPeriod.evening => l10n.homeGreetingEveningName(trimmed),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final headerDate = WeatherDateFormatter.formatHeaderDate(
      date,
      activeLanguage,
      l10n,
    );
    final avatarInitial = firstName.trim().isNotEmpty
        ? firstName.trim().characters.first.toUpperCase()
        : 'F';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSmMd,
        AppTokens.spaceMd,
        AppTokens.spaceMd,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    _greetingText(l10n),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceXs),
                IconButton(
                  key: const ValueKey('home_notification_bell'),
                  onPressed: onNotificationTap,
                  constraints: const BoxConstraints(
                    minWidth: AppTokens.touchTargetMin,
                    minHeight: AppTokens.touchTargetMin,
                  ),
                  icon: Badge.count(
                    key: const ValueKey('home_notification_unread_badge'),
                    count: unreadNotifications,
                    isLabelVisible: unreadNotifications > 0,
                    backgroundColor: AppColors.warningRed,
                    textColor: Colors.white,
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceXs),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('home_account_avatar_button'),
                    customBorder: const CircleBorder(),
                    onTap: onAvatarTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppTokens.touchTargetMin,
                        minHeight: AppTokens.touchTargetMin,
                      ),
                      child: Center(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  width: 1.5,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  avatarInitial,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            if (isAnonymousAccount)
                              PositionedDirectional(
                                bottom: -1,
                                end: -1,
                                child: Container(
                                  key: const ValueKey(
                                    'home_avatar_anonymous_dot',
                                  ),
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (cityName.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceSmMd,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: AppColors.accentSoft,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          cityName,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  headerDate,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14.5,
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
