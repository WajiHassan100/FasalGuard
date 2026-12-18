import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/mandi_rate.dart';

/// Defensive Firestore mapper for `mandi_prices/{cropId}_{cityId}_{yyyy-MM-dd}`.
abstract final class MandiPriceFirestoreMapper {
  MandiPriceFirestoreMapper._();

  static final RegExp _dateRegex = RegExp(
    r'^\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$',
  );

  static Map<String, dynamic> toFirestore(
    MandiPriceEntry entry, {
    bool serverTimestampEnteredAt = false,
  }) {
    final bool normalizedIsDemo =
        entry.source == MandiPriceSource.demoGenerator;

    return <String, dynamic>{
      'cropId': entry.cropId,
      'cityId': entry.cityId,
      'date': entry.date,
      'pricePerMaund': entry.pricePerMaund,
      'source': entry.source.id,
      if (entry.sourceNote != null && entry.sourceNote!.trim().isNotEmpty)
        'sourceNote': FirestoreSyncHelper.boundedString(entry.sourceNote!, 200),
      'isDemo': normalizedIsDemo,
      'enteredAt': serverTimestampEnteredAt
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(entry.enteredAt.toUtc()),
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static MandiPriceEntry? fromFirestore(
    Map<String, dynamic>? raw, {
    String? documentId,
  }) {
    if (raw == null) return null;
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final cropId = raw['cropId'];
      final cityId = raw['cityId'];
      final date = raw['date'];
      final price = raw['pricePerMaund'];
      final source = MandiPriceSource.tryFromId(raw['source']);
      final isDemo = raw['isDemo'];
      final enteredAt = FirestoreSyncHelper.parseDateTime(raw['enteredAt']);
      final rawSourceNote = raw['sourceNote'];

      if (cropId is! String ||
          cropId.trim().isEmpty ||
          cropId.contains('_') ||
          cityId is! String ||
          cityId.trim().isEmpty ||
          cityId.contains('_') ||
          date is! String ||
          !_dateRegex.hasMatch(date) ||
          price is! int ||
          price < 1 ||
          price > 1000000 ||
          source == null ||
          isDemo is! bool ||
          isDemo != (source == MandiPriceSource.demoGenerator) ||
          enteredAt == null) {
        return null;
      }

      if (rawSourceNote != null &&
          (rawSourceNote is! String || rawSourceNote.trim().length > 200)) {
        return null;
      }

      final cleanCropId = cropId.trim();
      final cleanCityId = cityId.trim();
      final expectedId = FirestorePaths.mandiPriceDocId(
        cleanCropId,
        cleanCityId,
        date,
      );
      if (documentId != null && documentId != expectedId) {
        return null;
      }

      // Verify calendar validity (e.g. avoid Feb 31 passing regex).
      final parsedDate = DateTime.tryParse('${date}T00:00:00Z');
      if (parsedDate == null ||
          parsedDate.year != int.parse(date.substring(0, 4)) ||
          parsedDate.month != int.parse(date.substring(5, 7)) ||
          parsedDate.day != int.parse(date.substring(8, 10))) {
        return null;
      }

      return MandiPriceEntry(
        cropId: cleanCropId,
        cityId: cleanCityId,
        date: date,
        pricePerMaund: price,
        source: source,
        sourceNote: (rawSourceNote as String?)?.trim(),
        isDemo: isDemo,
        enteredAt: enteredAt,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt MandiPrice ($documentId): $e');
      }
      return null;
    }
  }
}
