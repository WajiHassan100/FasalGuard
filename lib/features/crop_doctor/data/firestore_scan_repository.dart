import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../domain/diagnosis_rules.dart';
import '../domain/scan_record.dart';
import '../domain/scan_repository.dart';
import 'scan_firestore_mapper.dart';

/// Cloud Firestore implementation of [ScanRepository].
///
/// Stores ONLY scan metadata under `users/{uid}/scans/{scanId}`; photos remain
/// locally in app documents storage and resolve to `''` safely if absent.
class FirestoreScanRepository implements ScanRepository {
  FirestoreScanRepository({
    required this.firestore,
    required this.readUid,
    Future<Directory> Function()? documentsDirectoryProvider,
    this.maxStoredScans = DiagnosisRules.maxStoredScans,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final int maxStoredScans;
  final UidScopeTracker _uidScope = UidScopeTracker();

  List<ScanRecord> _cachedScans = const <ScanRecord>[];
  int _epoch = 0;
  int _inFlightWrites = 0;

  void resetCache() {
    _epoch += 1;
    _inFlightWrites = 0;
    _cachedScans = const <ScanRecord>[];
  }

  void _syncScope() {
    if (_uidScope.didChange(readUid())) {
      resetCache();
    }
  }

  String _requireUid(String operation) {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      throw NotSignedIn(operation);
    }
    return uid;
  }

  Future<Directory> _scansDir() async {
    final docsDir = await _documentsDirectoryProvider();
    return Directory('${docsDir.path}${Platform.pathSeparator}scans');
  }

  Future<String> _resolveLocalPhotoPath(
    Directory scansDir,
    String scanId,
  ) async {
    if (!scansDir.existsSync()) return '';
    for (final ext in const <String>['jpg', 'jpeg', 'png', 'webp']) {
      final candidate = File(
        '${scansDir.path}${Platform.pathSeparator}$scanId.$ext',
      );
      if (candidate.existsSync()) {
        return candidate.path;
      }
    }
    return '';
  }

  @override
  Future<String> savePhotoBytes(
    String scanId,
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    final scansDir = await _scansDir();
    if (!scansDir.existsSync()) {
      await scansDir.create(recursive: true);
    }
    final sanitizedExt = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final fileExt = sanitizedExt.isEmpty ? 'jpg' : sanitizedExt;
    final filePath =
        '${scansDir.path}${Platform.pathSeparator}$scanId.$fileExt';
    await File(filePath).writeAsBytes(bytes, flush: true);
    return filePath;
  }

  @override
  Future<List<ScanRecord>> getAll() async {
    _syncScope();
    final uid = _requireUid('crop_doctor.getScans');
    if (_inFlightWrites > 0) {
      return _cachedScans;
    }

    final startEpoch = _epoch;
    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore.collection(FirestorePaths.scans(uid)),
    );
    if (startEpoch != _epoch) {
      return _cachedScans;
    }

    final scansDir = await _scansDir();
    final loaded = <ScanRecord>[];
    for (final doc in snap.docs) {
      final localPath = await _resolveLocalPhotoPath(scansDir, doc.id);
      final parsed = ScanFirestoreMapper.fromFirestore(
        doc.data(),
        documentId: doc.id,
        localPhotoPath: localPath,
      );
      if (parsed != null) {
        loaded.add(parsed);
      }
    }
    loaded.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    _cachedScans = List<ScanRecord>.unmodifiable(
      loaded.take(maxStoredScans),
    );
    return _cachedScans;
  }

  @override
  Future<ScanRecord?> getById(String id) async {
    _syncScope();
    final uid = _requireUid('crop_doctor.getScanById');
    for (final cached in _cachedScans) {
      if (cached.id == id) return cached;
    }
    final doc = await FirestoreSyncHelper.getDocCacheSafe(
      firestore.doc(FirestorePaths.scanDoc(uid, id)),
    );
    final data = doc?.data();
    if (data == null) return null;
    final scansDir = await _scansDir();
    final localPath = await _resolveLocalPhotoPath(scansDir, id);
    return ScanFirestoreMapper.fromFirestore(
      data,
      documentId: id,
      localPhotoPath: localPath,
    );
  }

  @override
  Future<void> upsert(ScanRecord record) async {
    final uid = _requireUid('crop_doctor.upsertScan');
    _epoch += 1;

    final next = _cachedScans.where((e) => e.id != record.id).toList()
      ..add(record)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final evicted = <ScanRecord>[];
    while (next.length > maxStoredScans) {
      evicted.add(next.removeLast());
    }

    _cachedScans = List<ScanRecord>.unmodifiable(next);

    for (final removed in evicted) {
      if (removed.photoPath.isNotEmpty &&
          removed.photoPath != record.photoPath) {
        await _deleteFileQuietly(removed.photoPath);
      }
    }

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await FirestoreSyncHelper.commitCollectionDiff(
            firestore: firestore,
            collectionPath: FirestorePaths.scans(uid),
            upserts: <String, Map<String, dynamic>>{
              record.id: ScanFirestoreMapper.toFirestore(record),
            },
            deletions: evicted.map((e) => e.id),
          );
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'crop_doctor.upsertScan',
    );
  }

  @override
  Future<void> delete(String id) async {
    final uid = _requireUid('crop_doctor.deleteScan');
    _epoch += 1;

    ScanRecord? target;
    for (final item in _cachedScans) {
      if (item.id == id) {
        target = item;
        break;
      }
    }

    _cachedScans = List<ScanRecord>.unmodifiable(
      _cachedScans.where((e) => e.id != id),
    );

    if (target != null && target.photoPath.isNotEmpty) {
      await _deleteFileQuietly(target.photoPath);
    } else {
      final scansDir = await _scansDir();
      final resolved = await _resolveLocalPhotoPath(scansDir, id);
      if (resolved.isNotEmpty) {
        await _deleteFileQuietly(resolved);
      }
    }

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await firestore.doc(FirestorePaths.scanDoc(uid, id)).delete();
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'crop_doctor.deleteScan',
    );
  }

  Future<void> _deleteFileQuietly(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors cleanly.
    }
  }
}
