import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_origin.dart';

/// Combined origin snapshot across Firestore-backed catalog repositories.
@immutable
class CatalogOriginState {
  const CatalogOriginState({
    this.products,
    this.diseases,
    this.treatments,
  });

  final DataOrigin? products;
  final DataOrigin? diseases;
  final DataOrigin? treatments;

  DataOrigin get overall {
    final values = <DataOrigin>[
      ?products,
      ?diseases,
      ?treatments,
    ];
    if (values.isEmpty) return const DataOrigin.bundled();
    for (final origin in values) {
      if (origin.type == DataOriginType.bundledFallback) {
        return origin;
      }
    }
    for (final origin in values) {
      if (origin.type == DataOriginType.cached) {
        return origin;
      }
    }
    return values.first;
  }

  CatalogOriginState copyWith({
    DataOrigin? products,
    DataOrigin? diseases,
    DataOrigin? treatments,
  }) {
    return CatalogOriginState(
      products: products ?? this.products,
      diseases: diseases ?? this.diseases,
      treatments: treatments ?? this.treatments,
    );
  }
}

class CatalogOriginNotifier extends Notifier<CatalogOriginState> {
  @override
  CatalogOriginState build() => const CatalogOriginState();

  void setProductsOrigin(DataOrigin origin) {
    if (!ref.mounted) return;
    if (state.products == origin) return;
    state = state.copyWith(products: origin);
  }

  void setDiseasesOrigin(DataOrigin origin) {
    if (!ref.mounted) return;
    if (state.diseases == origin) return;
    state = state.copyWith(diseases: origin);
  }

  void setTreatmentsOrigin(DataOrigin origin) {
    if (!ref.mounted) return;
    if (state.treatments == origin) return;
    state = state.copyWith(treatments: origin);
  }
}

/// Live / Cached / Bundled-fallback origin state for catalogue data.
final catalogOriginProvider =
    NotifierProvider<CatalogOriginNotifier, CatalogOriginState>(
  CatalogOriginNotifier.new,
);

/// Live / Offline-cached origin state for Cloud Firestore mandi rates.
class MandiOriginNotifier extends Notifier<DataOrigin> {
  @override
  DataOrigin build() => const DataOrigin(type: DataOriginType.live);

  void setOrigin(DataOrigin origin) {
    if (!ref.mounted) return;
    if (state == origin) return;
    state = origin;
  }
}

final mandiOriginProvider = NotifierProvider<MandiOriginNotifier, DataOrigin>(
  MandiOriginNotifier.new,
);
