import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/farm_profile.dart';

/// Persistence contract for storing and loading [FarmProfile].
abstract interface class ProfileRepository {
  FarmProfile? loadProfile();
  Future<void> saveProfile(FarmProfile profile);
  Future<void> clearProfile();
}

/// SharedPreferences JSON implementation of [ProfileRepository].
class SharedPreferencesProfileRepository implements ProfileRepository {
  SharedPreferencesProfileRepository(this._prefs);

  final SharedPreferences? _prefs;

  @override
  FarmProfile? loadProfile() {
    final raw = _prefs?.getString(AppStorageKeys.farmProfile);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final profile = FarmProfile.fromJson(decoded);
        return profile.fullName.isEmpty ? null : profile;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<void> saveProfile(FarmProfile profile) async {
    await _prefs?.setString(
      AppStorageKeys.farmProfile,
      jsonEncode(profile.toJson()),
    );
  }

  @override
  Future<void> clearProfile() async {
    await _prefs?.remove(AppStorageKeys.farmProfile);
  }
}
