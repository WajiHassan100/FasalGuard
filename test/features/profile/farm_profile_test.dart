import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/features/profile/domain/crop_type.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';

void main() {
  group('FarmProfile', () {
    test('JSON round-trip preserves all fields', () {
      final createdAt = DateTime.utc(2026, 12, 16, 10, 30);
      final original = FarmProfile(
        fullName: 'Muhammad Tariq',
        cityId: 'multan',
        landAcres: 4.5,
        crops: [CropType.wheat.id, CropType.cotton.id],
        createdAt: createdAt,
      );

      final decoded = FarmProfile.fromJson(original.toJson());
      expect(decoded.fullName, original.fullName);
      expect(decoded.cityId, original.cityId);
      expect(decoded.landAcres, original.landAcres);
      expect(decoded.crops, original.crops);
      expect(decoded.createdAt, original.createdAt);
      expect(decoded.isComplete, isTrue);
    });
  });

  group('PakistanCities', () {
    test('contains all 10 required cities with Pakistan coordinates', () {
      expect(PakistanCities.all.length, 10);
      for (final city in PakistanCities.all) {
        expect(city.latitude, inInclusiveRange(23.5, 37.5));
        expect(city.longitude, inInclusiveRange(60.5, 78.0));
        expect(PakistanCities.findById(city.id), isNotNull);
      }
    });
  });
}
