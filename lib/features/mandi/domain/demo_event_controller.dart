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

  void clearAll() {
    if (state.mandiSpikes.isEmpty) return;
    state = const DemoEventState();
  }
}

final demoEventControllerProvider =
    NotifierProvider<DemoEventController, DemoEventState>(
  DemoEventController.new,
);
