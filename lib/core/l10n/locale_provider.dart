import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Supported UI languages for FasalGuard.
enum AppLanguage {
  english(
    locale: Locale('en'),
    storageCode: 'en',
    isRtl: false,
    isUrduArabic: false,
  ),
  urdu(
    locale: Locale('ur'),
    storageCode: 'ur',
    isRtl: true,
    isUrduArabic: true,
  ),
  romanUrdu(
    locale: Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'),
    storageCode: 'ur_Latn',
    isRtl: false,
    isUrduArabic: false,
  );

  const AppLanguage({
    required this.locale,
    required this.storageCode,
    required this.isRtl,
    required this.isUrduArabic,
  });

  final Locale locale;
  final String storageCode;
  final bool isRtl;
  final bool isUrduArabic;

  static AppLanguage fromStorageCode(String? code) {
    return switch (code) {
      'ur' => AppLanguage.urdu,
      'ur_Latn' => AppLanguage.romanUrdu,
      _ => AppLanguage.english,
    };
  }
}

/// Optional SharedPreferences instance preloaded at startup.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// Manages the active UI language and persists changes locally.
class LocaleController extends Notifier<AppLanguage> {
  @override
  AppLanguage build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppLanguage.fromStorageCode(
      prefs?.getString(AppStorageKeys.preferredLocale),
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (state == language) return;
    state = language;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString(AppStorageKeys.preferredLocale, language.storageCode);
  }
}

final localeControllerProvider =
    NotifierProvider<LocaleController, AppLanguage>(LocaleController.new);
