import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/data/data_unavailable.dart';
import '../../crops/domain/crop.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../domain/demo_event_controller.dart';
import '../domain/mandi_market.dart';
import '../domain/mandi_rate.dart';
import '../domain/sell_rules.dart';

/// Current UI selection state on the Mandi Rates tab.
@immutable
class MandiSelectionState {
  const MandiSelectionState({
    this.cropId,
    this.cityId,
    this.historyDays = SellRules.trendWindowDays,
  });

  final String? cropId;
  final String? cityId;
  final int historyDays;

  MandiSelectionState copyWith({
    String? cropId,
    String? cityId,
    int? historyDays,
  }) {
    return MandiSelectionState(
      cropId: cropId ?? this.cropId,
      cityId: cityId ?? this.cityId,
      historyDays: historyDays ?? this.historyDays,
    );
  }
}

class MandiSelectionController extends Notifier<MandiSelectionState> {
  @override
  MandiSelectionState build() => const MandiSelectionState();

  void selectCrop(String cropId) {
    if (state.cropId == cropId) return;
    state = state.copyWith(cropId: cropId);
  }

  void selectCity(String cityId) {
    if (state.cityId == cityId) return;
    state = state.copyWith(cityId: cityId);
  }

  void selectPair({required String cropId, required String cityId}) {
    state = MandiSelectionState(
      cropId: cropId,
      cityId: cityId,
      historyDays: state.historyDays,
    );
  }

  void setHistoryDays(int days) {
    if (state.historyDays == days) return;
    state = state.copyWith(historyDays: days);
  }
}

final mandiSelectionProvider =
    NotifierProvider<MandiSelectionController, MandiSelectionState>(
      MandiSelectionController.new,
    );

final effectiveMandiCityIdProvider = Provider<String>((ref) {
  final selection = ref.watch(mandiSelectionProvider);
  final selected = selection.cityId;
  if (selected != null && PakistanCities.findById(selected) != null) {
    return selected;
  }

  final profileCity = ref.watch(farmProfileProvider)?.cityId;
  if (profileCity != null && PakistanCities.findById(profileCity) != null) {
    return profileCity;
  }

  return PakistanCities.all.first.id;
});

final effectiveMandiCropIdProvider = Provider<String>((ref) {
  final selection = ref.watch(mandiSelectionProvider);
  final selected = selection.cropId;
  if (selected != null && selected.isNotEmpty) {
    return selected;
  }

  final profileCrops = ref.watch(farmProfileProvider)?.crops;
  if (profileCrops != null && profileCrops.isNotEmpty) {
    return profileCrops.first;
  }

  return 'wheat';
});

final allCropsCatalogProvider = FutureProvider<List<Crop>>(
  (ref) => ref.watch(cropRepositoryProvider).getAll(),
  retry: (_, _) => null,
);

final allMandiMarketsProvider = FutureProvider<List<MandiMarket>>(
  (ref) => ref.watch(mandiRepositoryProvider).getMarkets(),
  retry: (_, _) => null,
);

@immutable
class MandiRatesData {
  const MandiRatesData({
    required this.crop,
    required this.city,
    required this.allCrops,
    required this.currentRate,
    required this.history,
    required this.nearestComparisons,
    required this.allCropRatesInCity,
    required this.isSimulated,
  });

  final Crop crop;
  final PakistanCity city;
  final List<Crop> allCrops;
  final MandiRate? currentRate;
  final MandiHistory? history;
  final List<MandiMarketComparison> nearestComparisons;
  final List<MandiRate> allCropRatesInCity;
  final bool isSimulated;

  List<MandiMarketRate> get nearestMarkets => [
        for (final entry in nearestComparisons)
          if (entry.rate != null)
            MandiMarketRate(
              market: entry.market,
              rate: entry.rate!,
              distanceKm: entry.distanceKm,
            ),
      ];
}

final mandiRatesDataProvider = FutureProvider<MandiRatesData>(
  (ref) async {
    final demoEvents = ref.watch(demoEventControllerProvider);
    final selection = ref.watch(mandiSelectionProvider);
    final cropId = ref.watch(effectiveMandiCropIdProvider);
    final cityId = ref.watch(effectiveMandiCityIdProvider);

    final cropRepo = ref.watch(cropRepositoryProvider);
    final mandiRepo = ref.watch(mandiRepositoryProvider);

    final allCrops = await cropRepo.getAll();
    if (allCrops.isEmpty) {
      throw const DataUnavailable(
        'No crop catalog available',
        entity: 'crop',
      );
    }

    final crop = allCrops.firstWhere(
      (c) => c.id == cropId,
      orElse: () => allCrops.first,
    );
    final city = PakistanCities.findById(cityId) ?? PakistanCities.all.first;

    MandiRate? currentRate;
    try {
      currentRate = await mandiRepo.getCurrentPrice(crop.id, city.id);
    } on DataUnavailable catch (err) {
      if (!err.isNoPriceRecorded) rethrow;
    }

    MandiHistory? history;
    if (currentRate != null) {
      try {
        history = await mandiRepo.getHistory(
          crop.id,
          city.id,
          days: selection.historyDays,
        );
      } on DataUnavailable catch (err) {
        if (!err.isNoPriceRecorded) rethrow;
      }
    }

    final nearestComparisons = await mandiRepo.getNearestMarketComparisons(
      crop.id,
      city.id,
      limit: SellRules.defaultNearestMarketsLimit,
    );
    final allCropRatesInCity = await mandiRepo.getRates(cityId: city.id);

    final simulated = demoEvents.spikeFor(crop.id, city.id) != null;

    return MandiRatesData(
      crop: crop,
      city: city,
      allCrops: allCrops,
      currentRate: currentRate,
      history: history,
      nearestComparisons: nearestComparisons,
      allCropRatesInCity: allCropRatesInCity,
      isSimulated: simulated,
    );
  },
  retry: (_, _) => null,
);

typedef MandiAdvisorQuery = ({String cropId, String cityId});

@immutable
class MandiAdvisorData {
  const MandiAdvisorData({
    required this.crop,
    required this.city,
    required this.allCrops,
    required this.currentRate,
    required this.history,
    required this.nearestComparisons,
    required this.isSimulated,
  });

  final Crop crop;
  final PakistanCity city;
  final List<Crop> allCrops;
  final MandiRate? currentRate;
  final MandiHistory? history;
  final List<MandiMarketComparison> nearestComparisons;
  final bool isSimulated;

  List<MandiMarketRate> get nearestMarkets => [
        for (final entry in nearestComparisons)
          if (entry.rate != null)
            MandiMarketRate(
              market: entry.market,
              rate: entry.rate!,
              distanceKm: entry.distanceKm,
            ),
      ];

  MandiMarketRate? get ownMarketRate =>
      nearestMarkets.isEmpty ? null : nearestMarkets.first;
}

final mandiAdvisorDataProvider =
    FutureProvider.family<MandiAdvisorData, MandiAdvisorQuery>(
      (ref, query) async {
        final demoEvents = ref.watch(demoEventControllerProvider);
        final cropRepo = ref.watch(cropRepositoryProvider);
        final mandiRepo = ref.watch(mandiRepositoryProvider);

        final allCrops = await cropRepo.getAll();
        if (allCrops.isEmpty) {
          throw const DataUnavailable(
            'No crop catalog available',
            entity: 'crop',
          );
        }

        final crop = allCrops.firstWhere(
          (c) => c.id == query.cropId,
          orElse: () => allCrops.first,
        );
        final city =
            PakistanCities.findById(query.cityId) ?? PakistanCities.all.first;

        MandiRate? currentRate;
        try {
          currentRate = await mandiRepo.getCurrentPrice(crop.id, city.id);
        } on DataUnavailable catch (err) {
          if (!err.isNoPriceRecorded) rethrow;
        }

        MandiHistory? history;
        if (currentRate != null) {
          try {
            history = await mandiRepo.getHistory(
              crop.id,
              city.id,
              days: 30,
            );
          } on DataUnavailable catch (err) {
            if (!err.isNoPriceRecorded) rethrow;
          }
        }

        final nearestComparisons = await mandiRepo.getNearestMarketComparisons(
          crop.id,
          city.id,
          limit: SellRules.defaultNearestMarketsLimit,
        );

        final simulated = demoEvents.spikeFor(crop.id, city.id) != null;

        return MandiAdvisorData(
          crop: crop,
          city: city,
          allCrops: allCrops,
          currentRate: currentRate,
          history: history,
          nearestComparisons: nearestComparisons,
          isSimulated: simulated,
        );
      },
      retry: (_, _) => null,
    );
