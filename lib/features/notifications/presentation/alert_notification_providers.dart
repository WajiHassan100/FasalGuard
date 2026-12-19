import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../scheduler/domain/reschedule_event.dart';
import '../../scheduler/domain/spray_scheduler_service.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../data/alert_notification_service.dart';
import 'notification_inbox_provider.dart';
import 'notification_service_providers.dart';
import 'notification_settings_provider.dart';

final alertNotificationServiceProvider = Provider<AlertNotificationService>((
  ref,
) {
  return AlertNotificationService(
    notificationService: ref.watch(notificationServiceProvider),
    hasDedupeKey: (key) =>
        ref.read(notificationInboxProvider.notifier).hasDedupeKey(key),
    recordDedupeKey: (key) =>
        ref.read(notificationInboxProvider.notifier).recordDedupeKey(key),
    addInboxItem: (item) =>
        ref.read(notificationInboxProvider.notifier).addItem(item),
    now: ref.watch(notificationNowProvider),
  );
});

/// Connects live weather-reschedule and price-alert streams to
/// [AlertNotificationService] and evaluates pending alerts on app activation.
class AlertNotificationCoordinator {
  AlertNotificationCoordinator(this._ref);

  final Ref _ref;
  StreamSubscription<List<RescheduleEvent>>? _rescheduleSub;
  StreamSubscription<List<SprayNeedsAttentionEvent>>? _attentionSub;
  StreamSubscription<List<TriggeredPriceAlertDetail>>? _priceSub;
  final List<Future<void>> _inFlightDispatches = [];
  Future<void>? _activeEvaluation;
  bool _started = false;

  void _trackDispatch(Future<Object?> future) {
    late final Future<void> tracked;
    tracked = future
        .then<void>((_) {}, onError: (_, _) {})
        .whenComplete(() => _inFlightDispatches.remove(tracked));
    _inFlightDispatches.add(tracked);
  }

  void start() {
    if (_started || !_ref.mounted) return;
    _started = true;

    _rescheduleSub = _ref.read(rescheduleEventsStreamProvider).listen((events) {
      if (!_ref.mounted) return;
      _trackDispatch(
        _ref.read(alertNotificationServiceProvider).handleRescheduleBatch(
              events: events,
              settings: _ref.read(notificationSettingsProvider),
              language: _ref.read(localeControllerProvider),
            ),
      );
    });

    _attentionSub = _ref.read(sprayNeedsAttentionStreamProvider).listen((
      events,
    ) {
      if (!_ref.mounted) return;
      _trackDispatch(
        _ref.read(alertNotificationServiceProvider).handleNeedsAttentionBatch(
              events: events,
              settings: _ref.read(notificationSettingsProvider),
              language: _ref.read(localeControllerProvider),
            ),
      );
    });

    _priceSub = _ref
        .read(priceAlertEvaluatorProvider)
        .newlyTriggeredDetailsStream
        .listen((details) {
          if (!_ref.mounted) return;
          _trackDispatch(
            _ref
                .read(alertNotificationServiceProvider)
                .handleTriggeredPriceAlerts(
                  details: details,
                  settings: _ref.read(notificationSettingsProvider),
                  language: _ref.read(localeControllerProvider),
                ),
          );
        });
  }

  /// Waits until any alert notifications triggered by [evaluateOnAppActive]
  /// finish writing to the inbox and OS tray (essential for WorkManager isolates).
  Future<void> flushDispatches() async {
    await Future<void>.delayed(Duration.zero);
    while (_inFlightDispatches.isNotEmpty) {
      await Future.wait<void>(List<Future<void>>.of(_inFlightDispatches));
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Safely evaluates spray reschedules and price alerts when the app opens
  /// or returns to the foreground. Errors stay contained; offline caches apply.
  Future<void> evaluateOnAppActive() {
    if (_activeEvaluation != null) return _activeEvaluation!;
    final future = _runEvaluation();
    _activeEvaluation = future;
    future.whenComplete(() {
      if (identical(_activeEvaluation, future)) {
        _activeEvaluation = null;
      }
    });
    return future;
  }

  Future<void> _runEvaluation() async {
    if (!_ref.mounted) return;
    try {
      await _ref.read(spraySchedulerServiceProvider).evaluateReschedules();
    } catch (_) {
      // Weather/reschedule errors must never interrupt app startup/resume.
    }
    if (!_ref.mounted) return;
    try {
      await _ref.read(priceAlertEvaluatorProvider).evaluateAll();
    } catch (_) {
      // Price evaluation errors are handled gracefully per repository.
    }
  }

  void dispose() {
    unawaited(_rescheduleSub?.cancel());
    unawaited(_attentionSub?.cancel());
    unawaited(_priceSub?.cancel());
  }
}

final alertNotificationCoordinatorProvider =
    Provider<AlertNotificationCoordinator>((ref) {
      final coordinator = AlertNotificationCoordinator(ref);
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });
