import 'crop.dart';

/// Contract for loading supported crop definitions.
abstract interface class CropRepository {
  Future<List<Crop>> getAll();
  Future<Crop> getById(String id);
}
