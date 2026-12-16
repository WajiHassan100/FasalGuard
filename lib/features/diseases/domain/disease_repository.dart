import 'disease.dart';

/// Contract for querying crop diseases and closed-set AI vision labels.
abstract interface class DiseaseRepository {
  Future<List<Disease>> getByCrop(String cropId);
  Future<Disease> getById(String id);
  Future<Disease?> getByAiLabel(String label);
  Future<List<String>> getAiLabelsForCrop(String cropId);
}
