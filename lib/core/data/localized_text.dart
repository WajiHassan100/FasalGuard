import 'package:flutter/widgets.dart';

import '../l10n/locale_provider.dart';
import 'data_unavailable.dart';

/// Immutable tri-lingual text object (`en`, `ur`, `ur_Latn`) backed by seed JSON.
@immutable
class LocalizedText {
  const LocalizedText({
    required this.en,
    required this.ur,
    required this.urLatn,
  });

  factory LocalizedText.fromJson(
    dynamic raw, {
    String? entity,
    String? id,
    String fieldName = 'names',
  }) {
    if (raw is! Map) {
      throw DataUnavailable(
        'Missing or invalid localized object for $fieldName',
        entity: entity,
        id: id,
      );
    }

    final map = Map<String, dynamic>.from(raw);
    final en = map['en'];
    final ur = map['ur'];
    final urLatn = map['ur_Latn'];

    if (en is! String || en.trim().isEmpty) {
      throw DataUnavailable(
        'Missing en text for $fieldName',
        entity: entity,
        id: id,
      );
    }
    if (ur is! String || ur.trim().isEmpty) {
      throw DataUnavailable(
        'Missing ur text for $fieldName',
        entity: entity,
        id: id,
      );
    }
    if (urLatn is! String || urLatn.trim().isEmpty) {
      throw DataUnavailable(
        'Missing ur_Latn text for $fieldName',
        entity: entity,
        id: id,
      );
    }

    return LocalizedText(
      en: en.trim(),
      ur: ur.trim(),
      urLatn: urLatn.trim(),
    );
  }

  final String en;
  final String ur;
  final String urLatn;

  /// Resolves the localized value for the active [AppLanguage].
  String resolve(AppLanguage language) {
    return switch (language) {
      AppLanguage.english => en,
      AppLanguage.urdu => ur,
      AppLanguage.romanUrdu => urLatn,
    };
  }

  /// Resolves the localized value for a Flutter [Locale], falling back to `en`.
  String resolveLocale(Locale locale) {
    if (locale.languageCode == 'ur') {
      return locale.scriptCode == 'Latn' ? urLatn : ur;
    }
    return en;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'en': en,
      'ur': ur,
      'ur_Latn': urLatn,
    };
  }
}
