import 'dart:convert';

import 'package:flutter/services.dart';

import 'data_unavailable.dart';

/// Abstraction for loading and decoding JSON seed assets.
abstract interface class AssetJsonLoader {
  Future<Map<String, dynamic>> loadObject(String assetPath);
}

/// Default implementation reading bundled assets via [rootBundle].
class RootBundleJsonLoader implements AssetJsonLoader {
  const RootBundleJsonLoader();

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath);
    } catch (e) {
      throw DataUnavailable(
        'Could not load asset $assetPath: $e',
        entity: assetPath,
      );
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw DataUnavailable(
          'Root JSON in $assetPath must be an object',
          entity: assetPath,
        );
      }
      return decoded;
    } on DataUnavailable {
      rethrow;
    } catch (e) {
      throw DataUnavailable(
        'Malformed JSON in $assetPath: $e',
        entity: assetPath,
      );
    }
  }
}
