import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../data/firestore_price_alert_repository.dart';
import '../data/price_alert_repository.dart';
import 'mandi_rate.dart';
import 'price_alert.dart';

final priceAlertRepositoryProvider = Provider<PriceAlertRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  if (firestore != null) {
    return FirestorePriceAlertRepository(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
    );
  }
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesPriceAlertRepository(prefs);
});

/// Manages saved price alerts (create, cancel, delete, bulk updates).
class PriceAlertsNotifier extends Notifier<List<PriceAlert>> {
  int _idSequence = 0;

  @override
  List<PriceAlert> build() {
    final repo = ref.watch(priceAlertRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is SharedPreferencesPriceAlertRepository) {
      return repo.readSync();
    }
    if (uid != null && uid.isNotEmpty) {
      Future.microtask(reload);
    }
    return const [];
  }

  Future<void> reload() async {
    final repo = ref.read(priceAlertRepositoryProvider);
    final loaded = await repo.getAll();
    if (!ref.mounted) return;
    state = loaded;
  }

  Future<CreatePriceAlertResult> createAlert({
    required String cropId,
    required String cityId,
    required int targetPrice,
    required int currentPrice,
    DateTime? now,
  }) async {
    final failure = PriceAlertValidator.validateCreate(
      targetPrice: targetPrice,
      currentPrice: currentPrice,
      existingAlerts: state,
    );
    if (failure != null) return failure;

    final timestamp = now ?? DateTime.now();
    _idSequence += 1;
    final alert = PriceAlert(
      id: 'pa_${timestamp.microsecondsSinceEpoch}_$_idSequence',
      cropId: cropId,
      cityId: cityId,
      targetPrice: targetPrice,
      createdAt: timestamp,
      status: PriceAlertStatus.active,
    );

    final next = List<PriceAlert>.unmodifiable([alert, ...state]);
    state = next;
    await ref.read(priceAlertRepositoryProvider).saveAll(next);
    return CreatePriceAlertSuccess(alert);
  }

  Future<void> cancelAlert(String id) async {
    var changed = false;
    final next = state
        .map((alert) {
          if (alert.id == id && alert.status == PriceAlertStatus.active) {
            changed = true;
            return alert.copyWith(status: PriceAlertStatus.cancelled);
          }
          return alert;
        })
        .toList(growable: false);
    if (!changed) return;

    final unmodifiable = List<PriceAlert>.unmodifiable(next);
    state = unmodifiable;
    await ref.read(priceAlertRepositoryProvider).saveAll(unmodifiable);
  }

  Future<void> deleteAlert(String id) async {
    final next = state.where((a) => a.id != id).toList(growable: false);
    if (next.length == state.length) return;

    final unmodifiable = List<PriceAlert>.unmodifiable(next);
    state = unmodifiable;
    await ref.read(priceAlertRepositoryProvider).saveAll(unmodifiable);
  }

  Future<void> replaceAll(List<PriceAlert> alerts) async {
    final sorted = List<PriceAlert>.of(alerts)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final unmodifiable = List<PriceAlert>.unmodifiable(sorted);
    state = unmodifiable;
    await ref.read(priceAlertRepositoryProvider).saveAll(unmodifiable);
  }
}

final priceAlertsProvider =
    NotifierProvider<PriceAlertsNotifier, List<PriceAlert>>(
      PriceAlertsNotifier.new,
    );

/// All currently triggered price alerts, ordered newest first.
final triggeredAlertsProvider = Provider<List<PriceAlert>>((ref) {
  final alerts = ref.watch(priceAlertsProvider);
  return List<PriceAlert>.unmodifiable(
    alerts.where((a) => a.status == PriceAlertStatus.triggered),
  );
});

typedef CurrentRateReader =
    Future<MandiRate> Function(String cropId, String cityId, {DateTime? asOf});

/// Triggered price alert paired with the exact evaluated [MandiRate] that
/// caused it (used by notifications so source/date/simulated flags stay intact).
@immutable
class TriggeredPriceAlertDetail {
  const TriggeredPriceAlertDetail({
    required this.alert,
    required this.rate,
  });

  final PriceAlert alert;
  final MandiRate rate;
}

/// Evaluates active [PriceAlert]s against effective current mandi prices
/// (including any active simulated price hit) and emits newly triggered batches.
class PriceAlertEvaluator {
  PriceAlertEvaluator({
    required this.readCurrentRate,
    required this.readAlerts,
    required this.saveAlerts,
  });

  final CurrentRateReader readCurrentRate;
  final List<PriceAlert> Function() readAlerts;
  final Future<void> Function(List<PriceAlert> next) saveAlerts;

  final StreamController<List<PriceAlert>> _newlyTriggeredController =
      StreamController<List<PriceAlert>>.broadcast();
  final StreamController<List<TriggeredPriceAlertDetail>>
  _newlyTriggeredDetailsController =
      StreamController<List<TriggeredPriceAlertDetail>>.broadcast();
  Future<List<PriceAlert>>? _inFlight;
  bool _disposed = false;

  /// Emits newly transitioned alerts each time [evaluateAll] triggers one or more.
  Stream<List<PriceAlert>> get newlyTriggeredStream =>
      _newlyTriggeredController.stream;

  /// Emits triggered alerts together with their source/freshness metadata.
  Stream<List<TriggeredPriceAlertDetail>> get newlyTriggeredDetailsStream =>
      _newlyTriggeredDetailsController.stream;

  Future<List<PriceAlert>> evaluateAll([DateTime? now]) {
    if (_inFlight != null) return _inFlight!;
    final future = _runEvaluation(now);
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
    return future;
  }

  Future<List<PriceAlert>> _runEvaluation(DateTime? now) async {
    final currentAlerts = readAlerts();
    final activeAlerts = currentAlerts
        .where((a) => a.status == PriceAlertStatus.active)
        .toList(growable: false);
    if (activeAlerts.isEmpty) return const [];

    final evalTime = now ?? DateTime.now();
    final rateCache = <(String, String), MandiRate>{};

    for (final alert in activeAlerts) {
      final key = (alert.cropId, alert.cityId);
      if (rateCache.containsKey(key)) continue;
      try {
        final rate = await readCurrentRate(
          alert.cropId,
          alert.cityId,
          asOf: evalTime,
        );
        if (rate.isStale) continue;
        rateCache[key] = rate;
      } on DataUnavailable {
        continue;
      }
    }

    if (rateCache.isEmpty) return const [];

    final latestAlerts = readAlerts();
    final newlyTriggered = <PriceAlert>[];
    final newlyTriggeredDetails = <TriggeredPriceAlertDetail>[];
    final updated = latestAlerts
        .map((alert) {
          if (alert.status != PriceAlertStatus.active) return alert;
          final currentRate = rateCache[(alert.cropId, alert.cityId)];
          if (currentRate != null &&
              currentRate.pricePerMaund >= alert.targetPrice) {
            final triggered = alert.copyWith(
              status: PriceAlertStatus.triggered,
              triggeredAt: evalTime,
              triggeredPrice: currentRate.pricePerMaund,
            );
            newlyTriggered.add(triggered);
            newlyTriggeredDetails.add(
              TriggeredPriceAlertDetail(alert: triggered, rate: currentRate),
            );
            return triggered;
          }
          return alert;
        })
        .toList(growable: false);

    if (newlyTriggered.isEmpty) return const [];

    await saveAlerts(updated);
    if (!_disposed && !_newlyTriggeredController.isClosed) {
      _newlyTriggeredController.add(List<PriceAlert>.unmodifiable(newlyTriggered));
    }
    if (!_disposed && !_newlyTriggeredDetailsController.isClosed) {
      _newlyTriggeredDetailsController.add(
        List<TriggeredPriceAlertDetail>.unmodifiable(newlyTriggeredDetails),
      );
    }
    return List<PriceAlert>.unmodifiable(newlyTriggered);
  }

  void dispose() {
    _disposed = true;
    _newlyTriggeredController.close();
    _newlyTriggeredDetailsController.close();
  }
}

final priceAlertEvaluatorProvider = Provider<PriceAlertEvaluator>((ref) {
  final evaluator = PriceAlertEvaluator(
    readCurrentRate: (cropId, cityId, {DateTime? asOf}) =>
        ref.read(mandiRepositoryProvider).getCurrentPrice(
              cropId,
              cityId,
              asOf: asOf,
            ),
    readAlerts: () => ref.read(priceAlertsProvider),
    saveAlerts: (next) async {
      if (!ref.mounted) return;
      await ref.read(priceAlertsProvider.notifier).replaceAll(next);
    },
  );
  ref.onDispose(evaluator.dispose);
  return evaluator;
});
