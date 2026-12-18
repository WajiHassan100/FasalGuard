import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/diagnosis_rules.dart';
import '../domain/scan_record.dart';
import '../domain/scan_repository.dart';

/// Local persistence for Crop Doctor scans (SharedPreferences JSON + app docs photos).
class LocalScanRepository implements ScanRepository {
  LocalScanRepository({
    required SharedPreferences? preferences,
    Future<Directory> Function()? documentsDirectoryProvider,
    this.maxStoredScans = DiagnosisRules.maxStoredScans,
  }) : _prefs = preferences,
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final SharedPreferences? _prefs;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final int maxStoredScans;
  final List<ScanRecord> _inMemoryFallback = <ScanRecord>[];

  @override
  Future<List<ScanRecord>> getAll() async {
    return _readSorted();
  }

  @override
  Future<ScanRecord?> getById(String id) async {
    final all = _readSorted();
    for (final scan in all) {
      if (scan.id == id) return scan;
    }
    return null;
  }

  @override
  Future<String> savePhotoBytes(
    String scanId,
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    final docsDir = await _documentsDirectoryProvider();
    final scansDir = Directory('${docsDir.path}${Platform.pathSeparator}scans');
    if (!scansDir.existsSync()) {
      await scansDir.create(recursive: true);
    }
    final sanitizedExt = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final fileExt = sanitizedExt.isEmpty ? 'jpg' : sanitizedExt;
    final filePath =
        '${scansDir.path}${Platform.pathSeparator}$scanId.$fileExt';
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<void> upsert(ScanRecord record) async {
    final records = _readSorted().toList();
    records.removeWhere((item) => item.id == record.id);
    records.add(record);
    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final evictedPaths = <String>[];
    while (records.length > maxStoredScans) {
      final removed = records.removeLast();
      if (removed.photoPath.isNotEmpty &&
          removed.photoPath != record.photoPath) {
        evictedPaths.add(removed.photoPath);
      }
    }

    await _writeAll(records);
    for (final path in evictedPaths) {
      await _deleteFileQuietly(path);
    }
  }

  @override
  Future<void> delete(String id) async {
    final records = _readSorted().toList();
    ScanRecord? target;
    for (final record in records) {
      if (record.id == id) {
        target = record;
        break;
      }
    }
    if (target == null) return;

    records.removeWhere((record) => record.id == id);
    await _writeAll(records);
    if (target.photoPath.isNotEmpty) {
      await _deleteFileQuietly(target.photoPath);
    }
  }

  List<ScanRecord> _readSorted() {
    final prefs = _prefs;
    if (prefs == null) {
      return List<ScanRecord>.unmodifiable(_inMemoryFallback);
    }
    final raw = prefs.getString(AppStorageKeys.scanRecords);
    if (raw == null || raw.isEmpty) {
      return const <ScanRecord>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <ScanRecord>[];
      final items = <ScanRecord>[];
      for (final entry in decoded) {
        if (entry is Map) {
          try {
            items.add(ScanRecord.fromJson(Map<String, dynamic>.from(entry)));
          } catch (_) {
            // Skip malformed historical entry cleanly without discarding valid scans.
          }
        }
      }
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return List<ScanRecord>.unmodifiable(items);
    } catch (_) {
      return const <ScanRecord>[];
    }
  }

  Future<void> _writeAll(List<ScanRecord> records) async {
    final prefs = _prefs;
    if (prefs == null) {
      _inMemoryFallback
        ..clear()
        ..addAll(records);
      return;
    }
    final payload = jsonEncode(
      records.map((item) => item.toJson()).toList(growable: false),
    );
    await prefs.setString(AppStorageKeys.scanRecords, payload);
  }

  Future<void> _deleteFileQuietly(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (_) {
      // File cleanup failure should not block scan deletion or rotation.
    }
  }
}
