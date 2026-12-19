import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../mandi/domain/mandi_rate.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../scheduler/domain/reschedule_event.dart';
import '../../scheduler/domain/spray_task.dart';
import '../../scheduler/presentation/scheduler_formatters.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/notification_channel_spec.dart';
import '../domain/notification_inbox_item.dart';
import '../domain/notification_service.dart';
import '../domain/notification_settings.dart';

/// Dispatches weather reschedule, spray-attention, and price-alert notifications
/// with honest demo/simulated labels and persistent per-account deduplication.
class AlertNotificationService {
  AlertNotificationService({
    required this.notificationService,
    required this.hasDedupeKey,
    required this.recordDedupeKey,
    required this.addInboxItem,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final NotificationService notificationService;
  final Future<bool> Function(String key) hasDedupeKey;
  final Future<void> Function(String key) recordDedupeKey;
  final Future<bool> Function(NotificationInboxItem item) addInboxItem;
  final DateTime Function() _now;

  Future<void> _serialQueue = Future<void>.value();

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final next = _serialQueue.then((_) => action());
    _serialQueue = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }

  /// Sends one batched notification (and inbox entry) for auto-rescheduled
  /// spray tasks in [events]. Returns `true` if a new alert was recorded.
  Future<bool> handleRescheduleBatch({
    required List<RescheduleEvent> events,
    required NotificationSettings settings,
    required AppLanguage language,
  }) {
    return _enqueue(() async {
      if (!settings.effectiveWeatherAlertsEnabled) return false;

      final autoEvents = events
          .where((e) => e.reason != RescheduleReason.manual)
          .toList(growable: false);
      if (autoEvents.isEmpty) return false;

      final freshEvents = <RescheduleEvent>[];
      final freshKeys = <String>[];
      final seenInBatch = <String>{};

      for (final event in autoEvents) {
        final key =
            'weather_reschedule:${event.taskId}:${_karachiDateKey(event.oldDate)}:'
            '${_karachiDateKey(event.newDate)}:${event.reason.name}:'
            '${event.isSimulated ? 'sim' : 'real'}';
        if (!seenInBatch.add(key)) continue;
        if (await hasDedupeKey(key)) continue;
        freshEvents.add(event);
        freshKeys.add(key);
      }

      if (freshEvents.isEmpty) return false;

      for (final key in freshKeys) {
        await recordDedupeKey(key);
      }

      final l10n = lookupAppLocalizations(language.locale);
      final anySimulated = freshEvents.any((e) => e.isSimulated);

      final String title;
      final String body;
      final String payload;

      if (freshEvents.length == 1) {
        final single = freshEvents.first;
        final cropName = MandiFormatters.fallbackCropName(
          single.cropId,
          l10n,
          language,
        );
        final oldDate = SchedulerFormatters.dayAndMonth(
          single.oldDate,
          language,
        );
        final newDate = SchedulerFormatters.dayAndMonth(
          single.newDate,
          language,
        );
        final reasonText = SchedulerFormatters.rescheduleReasonLabel(
          l10n,
          single.reason,
        );
        title = anySimulated
            ? l10n.notificationsRescheduleSimTitle
            : l10n.notificationsRescheduleRealTitle;
        body = l10n.notificationsRescheduleSingleBody(
          cropName,
          oldDate,
          newDate,
          reasonText,
        );
        payload = AppRoutes.schedulerPath(taskId: single.taskId);
      } else {
        title = anySimulated
            ? l10n.notificationsRescheduleBatchSimTitle(freshEvents.length)
            : l10n.notificationsRescheduleBatchRealTitle(freshEvents.length);
        final entries = freshEvents.take(3).map((e) {
          final cropName = MandiFormatters.fallbackCropName(
            e.cropId,
            l10n,
            language,
          );
          final oldDate = SchedulerFormatters.dayAndMonth(e.oldDate, language);
          final newDate = SchedulerFormatters.dayAndMonth(e.newDate, language);
          return l10n.notificationsRescheduleBatchEntry(
            cropName,
            oldDate,
            newDate,
          );
        });
        final reasons = freshEvents
            .map((e) => SchedulerFormatters.rescheduleReasonLabel(l10n, e.reason))
            .toSet()
            .join(', ');
        final suffix = freshEvents.length > 3 ? '…' : '';
        body = '${entries.join(' • ')}$suffix ($reasons)';
        payload = AppRoutes.scheduler;
      }

      await _dispatchNowAndInbox(
        dedupeSeed: freshKeys.join('|'),
        channelId: NotificationChannelIds.weatherAlerts,
        channelName: l10n.notificationsChannelWeatherName,
        channelDescription: l10n.notificationsChannelWeatherDesc,
        highImportance: true,
        inboxType: NotificationInboxType.weatherAlert,
        title: title,
        body: body,
        payload: payload,
        isSimulated: anySimulated,
        isSampleData: false,
        language: language,
      );
      return true;
    });
  }

  /// Sends one batched notification when sprays hit the max auto-reschedule
  /// cap or when no safe day remains in the forecast.
  Future<bool> handleNeedsAttentionBatch({
    required List<SprayNeedsAttentionEvent> events,
    required NotificationSettings settings,
    required AppLanguage language,
  }) {
    return _enqueue(() async {
      if (!settings.effectiveWeatherAlertsEnabled || events.isEmpty) {
        return false;
      }

      final freshEvents = <SprayNeedsAttentionEvent>[];
      final freshKeys = <String>[];
      final seenInBatch = <String>{};

      for (final event in events) {
        final key =
            'weather_attention:${event.taskId}:'
            '${_karachiDateKey(event.scheduledDate)}:${event.reason.name}:'
            '${event.isSimulated ? 'sim' : 'real'}';
        if (!seenInBatch.add(key)) continue;
        if (await hasDedupeKey(key)) continue;
        freshEvents.add(event);
        freshKeys.add(key);
      }

      if (freshEvents.isEmpty) return false;

      for (final key in freshKeys) {
        await recordDedupeKey(key);
      }

      final l10n = lookupAppLocalizations(language.locale);
      final anySimulated = freshEvents.any((e) => e.isSimulated);
      final title = anySimulated
          ? l10n.notificationsAttentionSimTitle
          : l10n.notificationsAttentionRealTitle;

      final String body;
      final String payload;
      if (freshEvents.length == 1) {
        final single = freshEvents.first;
        final cropName = MandiFormatters.fallbackCropName(
          single.cropId,
          l10n,
          language,
        );
        final dayText = SchedulerFormatters.dayAndMonth(
          single.scheduledDate,
          language,
        );
        final reasonText = SchedulerFormatters.rescheduleReasonLabel(
          l10n,
          single.reason,
        );
        body = l10n.notificationsAttentionSingleBody(
          cropName,
          dayText,
          reasonText,
        );
        payload = AppRoutes.schedulerPath(taskId: single.taskId);
      } else {
        final reasons = freshEvents
            .map((e) => SchedulerFormatters.rescheduleReasonLabel(l10n, e.reason))
            .toSet()
            .join(', ');
        body = l10n.notificationsAttentionBatchBody(
          freshEvents.length,
          reasons,
        );
        payload = AppRoutes.scheduler;
      }

      await _dispatchNowAndInbox(
        dedupeSeed: freshKeys.join('|'),
        channelId: NotificationChannelIds.weatherAlerts,
        channelName: l10n.notificationsChannelWeatherName,
        channelDescription: l10n.notificationsChannelWeatherDesc,
        highImportance: true,
        inboxType: NotificationInboxType.weatherAlert,
        title: title,
        body: body,
        payload: payload,
        isSimulated: anySimulated,
        isSampleData: false,
        language: language,
      );
      return true;
    });
  }

  /// Sends one notification per newly triggered price alert, strictly deduped
  /// per `(alertId, Karachi date)` and always omitting sell/hold advice.
  Future<int> handleTriggeredPriceAlerts({
    required List<TriggeredPriceAlertDetail> details,
    required NotificationSettings settings,
    required AppLanguage language,
  }) {
    return _enqueue(() async {
      if (!settings.effectivePriceAlertsEnabled || details.isEmpty) {
        return 0;
      }

      final l10n = lookupAppLocalizations(language.locale);
      var sentCount = 0;

      for (final detail in details) {
        final rate = detail.rate;
        if (rate.isStale || rate.pricePerMaund <= 0) continue;

        final alert = detail.alert;
        final karachiDate = _karachiDateKey(rate.asOf);
        final dedupeKey = 'price_alert:${alert.id}:$karachiDate';
        if (await hasDedupeKey(dedupeKey)) continue;
        await recordDedupeKey(dedupeKey);

        final cropName = MandiFormatters.fallbackCropName(
          alert.cropId,
          l10n,
          language,
        );
        final cityName =
            PakistanCities.findById(alert.cityId)?.localizedName(language) ??
            alert.cityId;
        final priceText = MandiFormatters.formatPerMann(
          l10n,
          rate.pricePerMaund,
        );
        final dateText = SchedulerFormatters.dayAndMonth(rate.asOf, language);

        final isSimulated = rate.isSimulatedSpike;
        final isSampleData =
            !isSimulated &&
            (rate.isDemo || rate.source == MandiPriceSource.demoGenerator);
        final sourceText = _sourceLabel(
          rate: rate,
          isSimulated: isSimulated,
          isSampleData: isSampleData,
          l10n: l10n,
        );

        final title = isSimulated
            ? l10n.notificationsPriceSimTitle(cropName)
            : l10n.notificationsPriceTitle(cropName);
        final body = l10n.notificationsPriceBody(
          cropName,
          cityName,
          priceText,
          sourceText,
          dateText,
        );
        final payload = AppRoutes.mandiAdvisorPath(
          cropId: alert.cropId,
          cityId: alert.cityId,
        );

        await _dispatchNowAndInbox(
          dedupeSeed: dedupeKey,
          channelId: NotificationChannelIds.priceAlerts,
          channelName: l10n.notificationsChannelPriceName,
          channelDescription: l10n.notificationsChannelPriceDesc,
          highImportance: false,
          inboxType: NotificationInboxType.priceAlert,
          title: title,
          body: body,
          payload: payload,
          isSimulated: isSimulated,
          isSampleData: isSampleData,
          language: language,
        );
        sentCount++;
      }

      return sentCount;
    });
  }

  Future<void> _dispatchNowAndInbox({
    required String dedupeSeed,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required bool highImportance,
    required NotificationInboxType inboxType,
    required String title,
    required String body,
    required String payload,
    required bool isSimulated,
    required bool isSampleData,
    required AppLanguage language,
  }) async {
    final l10n = lookupAppLocalizations(language.locale);
    await notificationService.initialize();
    await notificationService.syncChannels(buildNotificationChannelConfigs(l10n));

    final notificationId = stableAlertNotificationId(dedupeSeed);
    final timestamp = _now().toUtc();

    await addInboxItem(
      NotificationInboxItem(
        id: 'notif_${notificationId}_${timestamp.microsecondsSinceEpoch}',
        type: inboxType,
        title: title,
        body: body,
        payload: payload,
        createdAt: timestamp,
        isSimulated: isSimulated,
        isSampleData: isSampleData,
      ),
    );

    await notificationService.showNow(
      NotificationDispatchRequest(
        id: notificationId,
        channelId: channelId,
        channelName: channelName,
        channelDescription: channelDescription,
        title: title,
        body: body,
        payload: payload,
        highImportance: highImportance,
      ),
    );
  }

  static String _sourceLabel({
    required MandiRate rate,
    required bool isSimulated,
    required bool isSampleData,
    required AppLocalizations l10n,
  }) {
    if (isSimulated) return l10n.notificationsPriceSourceSimulated;
    if (isSampleData) return l10n.notificationsPriceSourceSample;
    return switch (rate.source) {
      MandiPriceSource.adminManual => l10n.mandiSourceAdminManual,
      MandiPriceSource.amisImport => l10n.mandiSourceAmisImport,
      MandiPriceSource.demoGenerator => l10n.notificationsPriceSourceSample,
    };
  }

  static String _karachiDateKey(DateTime instant) {
    final day = KarachiTime.karachiDay(instant);
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Computes a deterministic positive 31-bit notification ID from [seed].
  static int stableAlertNotificationId(String seed) {
    final input = 'alert_notification:$seed';
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return 100000 + (hash & 0x3FFFFFFF);
  }
}
