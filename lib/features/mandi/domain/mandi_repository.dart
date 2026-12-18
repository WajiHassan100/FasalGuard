import 'mandi_market.dart';
import 'mandi_rate.dart';

/// Contract for querying daily mandi rates, historical series, and markets.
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

  Future<List<MandiMarket>> getMarkets();

  Future<List<NearestMandiMarket>> getNearestMarkets(
    String cityId, {
    int limit = 4,
  });

  Future<List<MandiMarketRate>> getMarketRates(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  });

  Future<List<MandiMarketComparison>> getNearestMarketComparisons(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  });
}
