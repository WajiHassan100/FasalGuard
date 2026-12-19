import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mandi/domain/price_alert.dart';
import '../../scheduler/domain/reschedule_event.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/domain/spray_advisor.dart';
import 'widgets/todays_focus_card.dart';

/// Injectable clock provider for Home greeting, focus selection, and weather scene.
final homeNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Category of an alert item surfaced in the Home Alerts section.
enum HomeAlertKind { reschedule, price, rain }

/// Single deduplicated Home alert entry.
@immutable
class HomeAlertEntry {
  const HomeAlertEntry.reschedule(this.rescheduleEvent)
      : kind = HomeAlertKind.reschedule,
        priceAlert = null,
        rainAlert = null;

  const HomeAlertEntry.price(this.priceAlert)
      : kind = HomeAlertKind.price,
        rescheduleEvent = null,
        rainAlert = null;

  const HomeAlertEntry.rain(this.rainAlert)
      : kind = HomeAlertKind.rain,
        rescheduleEvent = null,
        priceAlert = null;

  final HomeAlertKind kind;
  final RescheduleEvent? rescheduleEvent;
  final PriceAlert? priceAlert;
  final RainAlert? rainAlert;
}

/// Builds up to [maxItems] Home alerts, omitting any item already highlighted
/// inside [focusItem] so Alerts never repeat Today's focus.
List<HomeAlertEntry> resolveHomeAlerts({
  required TodaysFocusItem focusItem,
  required List<RescheduleEvent> recentRescheduleEvents,
  required List<PriceAlert> triggeredPriceAlerts,
  required List<RainAlert> rainAlerts,
  int maxItems = 2,
}) {
  if (maxItems <= 0) return const <HomeAlertEntry>[];

  final excludedPriceId =
      focusItem.kind == TodaysFocusKind.priceAlert
          ? focusItem.priceAlert?.id
          : null;
  final excludedRescheduleTaskId =
      focusItem.kind == TodaysFocusKind.rescheduleAttention
          ? (focusItem.sprayTask?.id ?? focusItem.rescheduleEvent?.taskId)
          : null;
  final excludedRainDay =
      focusItem.kind == TodaysFocusKind.weatherWarning &&
              focusItem.rainAlert != null
          ? KarachiTime.karachiDay(focusItem.rainAlert!.date)
          : null;

  final result = <HomeAlertEntry>[];

  for (final event in recentRescheduleEvents) {
    if (result.length >= maxItems) return result;
    if (excludedRescheduleTaskId != null &&
        event.taskId == excludedRescheduleTaskId) {
      continue;
    }
    result.add(HomeAlertEntry.reschedule(event));
  }

  for (final alert in triggeredPriceAlerts) {
    if (result.length >= maxItems) return result;
    if (excludedPriceId != null && alert.id == excludedPriceId) {
      continue;
    }
    result.add(HomeAlertEntry.price(alert));
  }

  for (final rain in rainAlerts) {
    if (result.length >= maxItems) return result;
    if (excludedRainDay != null &&
        KarachiTime.karachiDay(rain.date) == excludedRainDay) {
      continue;
    }
    result.add(HomeAlertEntry.rain(rain));
  }

  return List<HomeAlertEntry>.unmodifiable(result);
}
