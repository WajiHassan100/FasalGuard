import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../crop_doctor/domain/scan_quota.dart';
import '../domain/farm_profile.dart';
import '../domain/pakistan_cities.dart';

/// Parsed snapshot of the `users/{uid}` Firestore document.
@immutable
class CloudUserDocument {
  const CloudUserDocument({
    required this.profile,
    required this.plan,
  });

  final FarmProfile? profile;
  final SubscriptionPlan plan;
}

/// Maps `users/{uid}` Firestore payloads without ever writing the protected `plan` field.
abstract final class ProfileFirestoreMapper {
  ProfileFirestoreMapper._();

  static Map<String, dynamic> profileToFirestore(
    FarmProfile profile, {
    required DateTime updatedAt,
  }) {
    final trimmedName = FirestoreSyncHelper.boundedString(
      profile.fullName,
      FarmProfile.maxNameLength,
    );
    final crops = profile.crops
        .where((c) => c.trim().isNotEmpty)
        .take(5)
        .toList(growable: false);

    return <String, dynamic>{
      'profile': <String, dynamic>{
        'fullName': trimmedName,
        'cityId': profile.cityId,
        'landAcres': profile.landAcres,
        'crops': crops,
        'createdAt': Timestamp.fromDate(profile.createdAt.toUtc()),
        'updatedAt': Timestamp.fromDate(updatedAt.toUtc()),
        'schemaVersion': FirestorePaths.schemaVersion,
      },
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static CloudUserDocument? fromFirestore(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    if (!FirestoreSyncHelper.isSupportedSchema(raw)) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped unsupported users schema');
      }
      return null;
    }

    final rawPlan = raw['plan']?.toString().trim().toLowerCase();
    final plan =
        rawPlan == 'pro' ? SubscriptionPlan.pro : SubscriptionPlan.free;

    final rawProfile = raw['profile'];
    if (rawProfile == null) {
      return CloudUserDocument(profile: null, plan: plan);
    }
    if (rawProfile is! Map) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] corrupt profile map in user doc');
      }
      return CloudUserDocument(profile: null, plan: plan);
    }

    final map = Map<String, dynamic>.from(rawProfile);
    if (!FirestoreSyncHelper.isSupportedSchema(map)) {
      return CloudUserDocument(profile: null, plan: plan);
    }

    final fullName = map['fullName'];
    final cityId = map['cityId'];
    final landAcres = map['landAcres'];
    final cropsRaw = map['crops'];
    final createdAt = FirestoreSyncHelper.parseDateTime(map['createdAt']);

    if (fullName is! String ||
        !FarmProfile.isValidName(fullName) ||
        cityId is! String ||
        PakistanCities.findById(cityId) == null ||
        landAcres is! num ||
        !FarmProfile.isValidLandAcres(landAcres.toDouble()) ||
        cropsRaw is! List ||
        createdAt == null) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt FarmProfile payload');
      }
      return CloudUserDocument(profile: null, plan: plan);
    }

    final crops = cropsRaw
        .whereType<String>()
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList(growable: false);
    if (crops.isEmpty || crops.length != cropsRaw.length) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped FarmProfile with invalid crops');
      }
      return CloudUserDocument(profile: null, plan: plan);
    }

    return CloudUserDocument(
      profile: FarmProfile(
        fullName: fullName.trim(),
        cityId: cityId.trim(),
        landAcres: landAcres.toDouble(),
        crops: List<String>.unmodifiable(crops),
        createdAt: createdAt,
      ),
      plan: plan,
    );
  }
}
