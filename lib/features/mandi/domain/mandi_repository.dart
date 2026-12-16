import 'mandi_rate.dart';

/// Contract for querying daily mandi rates and historical series.
abstract interface class MandiRepository {
  Future<List<MandiRate>> getRates({
    String? cropId,
    String? cityId,
    DateTime? asOf,
  });

  Future<MandiRate> getCurrentPrice(
    String cropId,
    String cityId, {
    DateTime? asOf,
  });

  Future<MandiHistory> getHistory(
    String cropId,
    String cityId, {
    int days = 30,
    DateTime? asOf,
  });
}
