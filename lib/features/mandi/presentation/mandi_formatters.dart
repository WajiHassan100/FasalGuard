import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../store/domain/store_rules.dart';
import '../domain/mandi_rate.dart';

/// Shared localized formatting helpers for Mandi Rates, Sell Advisor, and Alerts.
/// Always uses Western digits (`0-9`) with thousands separators.
abstract final class MandiFormatters {
  MandiFormatters._();

  static String formatPkr(AppLocalizations l10n, int amount) {
    return l10n.pricePkr(StoreRules.formatNumber(amount));
  }

  static String formatPerMann(AppLocalizations l10n, int amount) {
    return l10n.mandiRatePerMann(StoreRules.formatNumber(amount));
  }

  /// Computes PKR delta vs yesterday, preferring exact yesterday history
  /// price when provided and falling back to [MandiRate.changePct].
  static int priceDiffVsYesterday(MandiRate rate, {int? yesterdayPrice}) {
    if (yesterdayPrice != null && yesterdayPrice > 0) {
      return rate.pricePerMaund - yesterdayPrice;
    }
    final factor = 1 + (rate.changePct / 100.0);
    if (factor <= 0) return 0;
    final approxPrev = rate.pricePerMaund / factor;
    return (rate.pricePerMaund - approxPrev).round();
  }

  static String formatDelta(
    AppLocalizations l10n,
    MandiRate rate, {
    int? yesterdayPrice,
  }) {
    final diff = priceDiffVsYesterday(rate, yesterdayPrice: yesterdayPrice);
    final sign = diff > 0 ? '+' : (diff < 0 ? '-' : '');
    final pctSign = rate.changePct > 0 ? '+' : '';
    final absDiff = StoreRules.formatNumber(diff.abs());
    final absPct = rate.changePct.toStringAsFixed(1);
    return '$sign${l10n.pricePkr(absDiff)} ($pctSign$absPct%)';
  }

  static String formatShortChangePct(double changePct) {
    final sign = changePct > 0 ? '+' : '';
    return '$sign${changePct.toStringAsFixed(1)}%';
  }

  static String formatDistance(AppLocalizations l10n, double distanceKm) {
    if (distanceKm < 1.0) {
      return l10n.mandiDistanceZero;
    }
    return l10n.mandiDistanceKm(distanceKm.round().toString());
  }

  static String formatShortAxisDate(
    AppLocalizations l10n,
    DateTime date, {
    required bool isShortRange,
  }) {
    if (isShortRange) {
      return switch (date.weekday) {
        DateTime.monday => l10n.weekdayMonShort,
        DateTime.tuesday => l10n.weekdayTueShort,
        DateTime.wednesday => l10n.weekdayWedShort,
        DateTime.thursday => l10n.weekdayThuShort,
        DateTime.friday => l10n.weekdayFriShort,
        DateTime.saturday => l10n.weekdaySatShort,
        DateTime.sunday => l10n.weekdaySunShort,
        _ => '${date.day}/${date.month}',
      };
    }
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m';
  }

  static String formatScrubDate(AppLocalizations l10n, DateTime date) {
    final weekday = formatShortAxisDate(l10n, date, isShortRange: true);
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$weekday $d/$m';
  }

  static String formatDateTimeShort(DateTime dateTime) {
    final local = dateTime.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$d/$m $hh:$mm';
  }

  static IconData cropIcon(String iconKey) {
    return switch (iconKey) {
      'wheat' => Icons.grass_rounded,
      'rice' => Icons.spa_rounded,
      'cotton' => Icons.filter_vintage_rounded,
      'sugarcane' => Icons.forest_rounded,
      'maize' => Icons.eco_rounded,
      _ => Icons.agriculture_rounded,
    };
  }

  static String fallbackCropName(
    String cropId,
    AppLocalizations l10n,
    AppLanguage lang,
  ) {
    return switch (cropId) {
      'wheat' => l10n.cropWheat,
      'rice' => l10n.cropRice,
      'cotton' => l10n.cropCotton,
      'sugarcane' => l10n.cropSugarcane,
      'maize' => l10n.cropMaize,
      _ => cropId,
    };
  }
}
