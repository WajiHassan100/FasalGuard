import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/image_picker_service.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_repository.dart';
import 'package:fasalguard/features/diseases/domain/disease.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';

/// Valid 1x1 PNG bytes so Flutter's image widgets decode cleanly in tests.
final Uint8List kTestLeafPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class RecordedDiagnosisCall {
  const RecordedDiagnosisCall({
    required this.cropId,
    required this.mimeType,
    required this.allowedLabels,
  });

  final String cropId;
  final String mimeType;
  final List<String> allowedLabels;
}

/// Deterministic test double for [DiagnosisModel] avoiding Firebase/network calls.
class FakeDiagnosisModel implements DiagnosisModel {
  FakeDiagnosisModel({List<Object> scripted = const <Object>[]})
    : _scripted = List<Object>.of(scripted);

  final List<Object> _scripted;
  final List<RecordedDiagnosisCall> recordedCalls = <RecordedDiagnosisCall>[];
  int _index = 0;

  void enqueue(Object outcome) => _scripted.add(outcome);

  @override
  Future<RawDiagnosisOutput> classifyLeaf({
    required Uint8List imageBytes,
    required String mimeType,
    required String cropId,
    required List<String> allowedLabels,
    required List<Disease> candidateDiseases,
  }) async {
    recordedCalls.add(
      RecordedDiagnosisCall(
        cropId: cropId,
        mimeType: mimeType,
        allowedLabels: List<String>.unmodifiable(allowedLabels),
      ),
    );
    if (_index >= _scripted.length) {
      throw const AgentError(
        type: AgentErrorType.invalidResponse,
        technicalDetail: 'No scripted diagnosis output remaining',
      );
    }
    final next = _scripted[_index++];
    if (next is AgentError) throw next;
    if (next is RawDiagnosisOutput) return next;
    throw StateError('Unsupported scripted item $next');
  }
}

/// Deterministic test double for [ImagePickerService].
class FakeImagePickerService implements ImagePickerService {
  FakeImagePickerService({PickImageOutcome? nextOutcome})
    : _outcomes = <PickImageOutcome>[?nextOutcome];

  final List<PickImageOutcome> _outcomes;
  int pickCalls = 0;

  void enqueue(PickImageOutcome outcome) => _outcomes.add(outcome);

  @override
  Future<PickImageOutcome> pickLeafPhoto({required bool fromCamera}) async {
    pickCalls += 1;
    if (_outcomes.isEmpty) {
      return PickImageSuccess(
        bytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        fileExtension: 'png',
      );
    }
    if (_outcomes.length == 1) {
      return _outcomes.first;
    }
    return _outcomes.removeAt(0);
  }
}

/// Pure in-memory [ScanRepository] for fast deterministic FakeAsync widget tests.
class FakeScanRepository implements ScanRepository {
  final List<ScanRecord> _records = <ScanRecord>[];

  @override
  Future<List<ScanRecord>> getAll() async {
    final copy = List<ScanRecord>.of(_records)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<ScanRecord>.unmodifiable(copy);
  }

  @override
  Future<ScanRecord?> getById(String id) async {
    for (final item in _records) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<String> savePhotoBytes(
    String scanId,
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    return 'memory://scans/$scanId.$extension';
  }

  @override
  Future<void> upsert(ScanRecord record) async {
    _records.removeWhere((item) => item.id == record.id);
    _records.add(record);
    _records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> delete(String id) async {
    _records.removeWhere((item) => item.id == id);
  }
}

/// Deterministic 7-day sunny Multan weather forecast fixture for Crop Doctor tests.
WeatherForecast buildTestMultanForecast() {
  final day0 = DateTime.utc(2026, 12, 17);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];
  for (var d = 0; d < 7; d++) {
    final dayStartUtc = day0.add(Duration(days: d)).subtract(KarachiTime.karachiOffset);
    daily.add(
      DailyForecast(
        date: dayStartUtc,
        weatherCode: 0,
        tempMaxC: 26.0,
        tempMinC: 14.0,
        precipitationProbabilityMax: 5,
        precipitationSumMm: 0.0,
        windSpeedMaxKmh: 8.0,
        sunrise: dayStartUtc.add(const Duration(hours: 6)),
        sunset: dayStartUtc.add(const Duration(hours: 17)),
      ),
    );
    for (var h = 0; h < 24; h++) {
      hourly.add(
        HourlyPoint(
          time: dayStartUtc.add(Duration(hours: h)),
          temperatureC: h >= 10 && h <= 16 ? 25.0 : 18.0,
          precipitationProbability: 5,
          precipitationMm: 0.0,
          windSpeedKmh: 8.0,
          weatherCode: 0,
        ),
      );
    }
  }
  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: day0.subtract(KarachiTime.karachiOffset).add(const Duration(hours: 9)),
      temperatureC: 25.0,
      relativeHumidity: 48,
      weatherCode: 0,
      windSpeedKmh: 8.0,
      precipitationMm: 0.0,
    ),
    daily: List<DailyForecast>.unmodifiable(daily),
    hourly: List<HourlyPoint>.unmodifiable(hourly),
    fetchedAt: DateTime.utc(2026, 12, 17, 6),
    isFromCache: false,
  );
}
