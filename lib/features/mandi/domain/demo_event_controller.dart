import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents an in-memory simulated mandi price spike (never stored in seed JSON).
@immutable
class MandiSpikeOverride {
  const MandiSpikeOverride({
    required this.cropId,
    required this.cityId,
    required this.pricePerMaund,
    required this.triggeredAt,
  });

  final String cropId;
  final String cityId;
  final int pricePerMaund;
  final DateTime triggeredAt;

  bool get isSimulatedEvent => true;
}

/// Immutable collection of active simulated demo events.
@immutable
class DemoEventState {
  const DemoEventState({
    this.mandiSpikes = const <String, MandiSpikeOverride>{},
  });

  final Map<String, MandiSpikeOverride> mandiSpikes;

  static String keyFor(String cropId, String cityId) => '${cropId}_$cityId';

  MandiSpikeOverride? spikeFor(String cropId, String cityId) =>
      mandiSpikes[keyFor(cropId, cityId)];
}

/// Controls simulated demo triggers (e.g. mandi price spikes) outside seed JSON.
class DemoEventController extends Notifier<DemoEventState> {
  @override
  DemoEventState build() => const DemoEventState();

  void triggerPriceSpike({
    required String cropId,
    required String cityId,
    required int pricePerMaund,
  }) {
    if (pricePerMaund <= 0) return;
    final updated = Map<String, MandiSpikeOverride>.from(state.mandiSpikes);
    updated[DemoEventState.keyFor(cropId, cityId)] = MandiSpikeOverride(
      cropId: cropId,
      cityId: cityId,
      pricePerMaund: pricePerMaund,
      triggeredAt: DateTime.now(),
    );
    state = DemoEventState(
      mandiSpikes: Map<String, MandiSpikeOverride>.unmodifiable(updated),
    );
  }

  void clearPriceSpike({
    required String cropId,
    required String cityId,
  }) {
    final key = DemoEventState.keyFor(cropId, cityId);
    if (!state.mandiSpikes.containsKey(key)) return;
    final updated = Map<String, MandiSpikeOverride>.from(state.mandiSpikes)
      ..remove(key);
    state = DemoEventState(
      mandiSpikes: Map<String, MandiSpikeOverride>.unmodifiable(updated),
    );
  }

  /// Simulates an in-memory ~2% above-target price spike for today only.
  /// Never persisted; clearing or restarting the app resets back to demo base.
  void simulatePriceHit({
    required String cropId,
    required String cityId,
    required int targetPrice,
  }) {
    final scaled = (targetPrice * 1.02).round();
    final spikePrice = scaled <= targetPrice ? targetPrice + 1 : scaled;
    triggerPriceSpike(
      cropId: cropId,
      cityId: cityId,
      pricePerMaund: spikePrice,
    );
  }

  /// Clears all simulated demo events.
  void clear() => clearAll();

  void clearAll() {
    if (state.mandiSpikes.isEmpty) return;
    state = const DemoEventState();
  }
}

final demoEventControllerProvider =
    NotifierProvider<DemoEventController, DemoEventState>(
  DemoEventController.new,
);

/// Active in-memory simulated price hit override for `(cropId, cityId)`, if any.
final activePriceSimulationProvider =
    Provider.family<MandiSpikeOverride?, ({String cropId, String cityId})>((
      ref,
      query,
    ) {
      return ref
          .watch(demoEventControllerProvider)
          .spikeFor(query.cropId, query.cityId);
    });

/// Whether any simulated price event is currently active in memory.
final hasActivePriceSimulationProvider = Provider<bool>((ref) {
  return ref.watch(demoEventControllerProvider).mandiSpikes.isNotEmpty;
});
