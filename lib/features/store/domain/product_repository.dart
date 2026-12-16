import 'product.dart';

/// Contract for querying Agri-Store products.
abstract interface class ProductRepository {
  Future<List<Product>> getAll({
    ProductCategory? category,
    String? cropId,
    bool sponsoredOnly = false,
    String? query,
  });

  Future<Product> getById(String id);

  Future<List<Product>> getRecommendedForDisease(String diseaseId);
}
