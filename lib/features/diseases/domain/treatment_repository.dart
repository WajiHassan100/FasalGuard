import 'treatment.dart';

/// Contract for loading treatment plans for a diagnosed disease.
abstract interface class TreatmentRepository {
  Future<List<Treatment>> getAll();
  Future<Treatment> getForDisease(String diseaseId);
}
