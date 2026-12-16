import 'package:flutter/foundation.dart';

import '../../../core/l10n/locale_provider.dart';

/// Static geographic reference record for a supported Pakistani city.
@immutable
class PakistanCity {
  const PakistanCity({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.nameRomanUr,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String nameEn;
  final String nameUr;
  final String nameRomanUr;
  final double latitude;
  final double longitude;

  String localizedName(AppLanguage language) {
    return switch (language) {
      AppLanguage.english => nameEn,
      AppLanguage.urdu => nameUr,
      AppLanguage.romanUrdu => nameRomanUr,
    };
  }
}

/// Static geographic catalog of supported agricultural hubs in Pakistan.
abstract final class PakistanCities {
  static const List<PakistanCity> all = [
    PakistanCity(
      id: 'multan',
      nameEn: 'Multan',
      nameUr: 'ملتان',
      nameRomanUr: 'Multan',
      latitude: 30.1575,
      longitude: 71.5249,
    ),
    PakistanCity(
      id: 'lahore',
      nameEn: 'Lahore',
      nameUr: 'لاہور',
      nameRomanUr: 'Lahore',
      latitude: 31.5204,
      longitude: 74.3587,
    ),
    PakistanCity(
      id: 'faisalabad',
      nameEn: 'Faisalabad',
      nameUr: 'فیصل آباد',
      nameRomanUr: 'Faisalabad',
      latitude: 31.4504,
      longitude: 73.1350,
    ),
    PakistanCity(
      id: 'sahiwal',
      nameEn: 'Sahiwal',
      nameUr: 'ساہیوال',
      nameRomanUr: 'Sahiwal',
      latitude: 30.6682,
      longitude: 73.1114,
    ),
    PakistanCity(
      id: 'bahawalpur',
      nameEn: 'Bahawalpur',
      nameUr: 'بہاولپور',
      nameRomanUr: 'Bahawalpur',
      latitude: 29.3544,
      longitude: 71.6911,
    ),
    PakistanCity(
      id: 'sargodha',
      nameEn: 'Sargodha',
      nameUr: 'سرگودھا',
      nameRomanUr: 'Sargodha',
      latitude: 32.0740,
      longitude: 72.6861,
    ),
    PakistanCity(
      id: 'gujranwala',
      nameEn: 'Gujranwala',
      nameUr: 'گوجرانوالہ',
      nameRomanUr: 'Gujranwala',
      latitude: 32.1877,
      longitude: 74.1945,
    ),
    PakistanCity(
      id: 'hyderabad',
      nameEn: 'Hyderabad',
      nameUr: 'حیدرآباد',
      nameRomanUr: 'Hyderabad',
      latitude: 25.3960,
      longitude: 68.3578,
    ),
    PakistanCity(
      id: 'karachi',
      nameEn: 'Karachi',
      nameUr: 'کراچی',
      nameRomanUr: 'Karachi',
      latitude: 24.8607,
      longitude: 67.0011,
    ),
    PakistanCity(
      id: 'peshawar',
      nameEn: 'Peshawar',
      nameUr: 'پشاور',
      nameRomanUr: 'Peshawar',
      latitude: 34.0151,
      longitude: 71.5249,
    ),
  ];

  static PakistanCity? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final city in all) {
      if (city.id == id) return city;
    }
    return null;
  }
}
