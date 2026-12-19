import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/firestore_paths.dart';

/// Builds a no-index ascending document-ID range query over `mandi_prices`.
///
/// Uses default ascending `__name__` ordering without `orderBy` or `limit` so
/// Cloud Firestore never demands a composite or descending document-ID index.
Query<Map<String, dynamic>> buildMandiPriceRangeQuery(
  FirebaseFirestore firestore, {
  required String cropId,
  required String cityId,
  required String lowerBoundDate,
  required String upperBoundDate,
}) {
  final lowerDocId = FirestorePaths.mandiPriceDocId(
    cropId,
    cityId,
    lowerBoundDate,
  );
  final upperDocId = FirestorePaths.mandiPriceDocId(
    cropId,
    cityId,
    upperBoundDate,
  );

  return firestore
      .collection(FirestorePaths.mandiPricesCollection)
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: lowerDocId)
      .where(FieldPath.documentId, isLessThanOrEqualTo: upperDocId);
}
