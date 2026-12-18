import 'package:flutter/foundation.dart';

import 'scan_record.dart';

/// Persistence contract for saved Crop Doctor scan records and local photo files.
///
/// Designed behind an interface so local storage can be swapped for cloud sync later.
abstract interface class ScanRepository {
  /// Returns saved scans sorted newest-first.
  Future<List<ScanRecord>> getAll();

  /// Returns a saved scan by [id], or null if missing.
  Future<ScanRecord?> getById(String id);

  /// Stores [bytes] in app-private storage for [scanId] and returns its file path.
  Future<String> savePhotoBytes(
    String scanId,
    Uint8List bytes, {
    String extension = 'jpg',
  });

  /// Saves or updates [record], maintaining newest-first order and storage caps.
  Future<void> upsert(ScanRecord record);

  /// Removes scan [id] and deletes its stored photo file if present.
  Future<void> delete(String id);
}
