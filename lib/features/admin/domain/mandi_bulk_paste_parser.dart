import 'package:flutter/foundation.dart';

import '../../mandi/domain/mandi_rate.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../weather/domain/karachi_time.dart';

/// A single validated row parsed from pasted CSV/TSV mandi price text.
@immutable
class MandiBulkPasteRow {
  const MandiBulkPasteRow({
    required this.lineNumber,
    required this.cropId,
    required this.cityId,
    required this.date,
    required this.pricePerMaund,
  });

  final int lineNumber;
  final String cropId;
  final String cityId;
  final String date;
  final int pricePerMaund;

  String get docId => '${cropId}_${cityId}_$date';
  String get pairKey => '${cropId}_$cityId';
}

/// A rejected line from pasted mandi price input with its 1-based line number.
@immutable
class MandiBulkPasteRowError {
  const MandiBulkPasteRowError({
    required this.lineNumber,
    required this.rawLine,
    required this.reason,
  });

  final int lineNumber;
  final String rawLine;
  final String reason;
}

/// Result of parsing raw pasted CSV/TSV text without contacting Firestore.
@immutable
class MandiBulkPasteParseResult {
  const MandiBulkPasteParseResult({
    required this.validRows,
    required this.errors,
    required this.headerSkipped,
  });

  final List<MandiBulkPasteRow> validRows;
  final List<MandiBulkPasteRowError> errors;
  final bool headerSkipped;

  bool get hasAnyRows => validRows.isNotEmpty || errors.isNotEmpty;
}

/// Annotated preview row evaluated against existing Firestore prices and switches.
@immutable
class MandiBulkPastePreviewRow {
  const MandiBulkPastePreviewRow({
    required this.row,
    required this.existsInStore,
    required this.willSkipExisting,
    required this.willOverwrite,
    this.previousPrice,
    this.jumpPercent,
  });

  final MandiBulkPasteRow row;
  final bool existsInStore;
  final bool willSkipExisting;
  final bool willOverwrite;
  final int? previousPrice;
  final double? jumpPercent;

  bool get exceedsJumpThreshold =>
      !willSkipExisting && jumpPercent != null && jumpPercent! > 30.0;
}

/// Full pre-write validation preview combining parser errors, existing doc skips/overwrites,
/// and >30% price jump warnings.
@immutable
class MandiBulkPastePreview {
  const MandiBulkPastePreview({
    required this.parseResult,
    required this.rows,
    required this.toCreateCount,
    required this.toOverwriteCount,
    required this.skipExistingCount,
    required this.largeJumpRows,
  });

  final MandiBulkPasteParseResult parseResult;
  final List<MandiBulkPastePreviewRow> rows;
  final int toCreateCount;
  final int toOverwriteCount;
  final int skipExistingCount;
  final List<MandiBulkPastePreviewRow> largeJumpRows;

  List<MandiBulkPasteRow> get writeableRows => [
        for (final item in rows)
          if (!item.willSkipExisting) item.row,
      ];

  int get errorCount => parseResult.errors.length;
  int get totalWriteCount => writeableRows.length;
}

/// Pure parser and validator for bulk pasted `cropId, cityId, date, pricePerMaund` rows.
abstract final class MandiBulkPasteParser {
  static const int minPricePkr = 1;
  static const int maxPricePkr = 1000000;
  static const double largeJumpThresholdRatio = 0.30;

  static const String sampleTemplate =
      'cropId,cityId,date,pricePerMaund\n'
      'wheat,multan,2026-12-18,3950\n'
      'rice,lahore,2026-12-18,4600';

  static final RegExp _isoDateRegex = RegExp(
    r'^(\d{4})-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$',
  );

  static const Set<String> _headerCol0 = {'cropid', 'crop_id', 'crop'};
  static const Set<String> _headerCol1 = {'cityid', 'city_id', 'city'};
  static const Set<String> _headerCol2 = {'date', 'price_date', 'day'};
  static const Set<String> _headerCol3 = {
    'pricepermaund',
    'price_per_maund',
    'price',
    'rate',
    'pricepkr',
  };

  /// Parses comma- or tab-separated rows with optional header and tolerates extra spaces.
  static MandiBulkPasteParseResult parse(
    String rawInput, {
    required DateTime now,
    Set<String>? allowedCropIds,
  }) {
    final validCrops =
        allowedCropIds ?? {for (final crop in CropType.values) crop.id};
    final validCities = {for (final city in PakistanCities.all) city.id};
    final todayKarachi = KarachiTime.karachiDay(now);

    final lines = rawInput.split(RegExp(r'\r?\n'));
    final validRows = <MandiBulkPasteRow>[];
    final errors = <MandiBulkPasteRowError>[];
    final seenDocLines = <String, int>{};
    var checkedFirstNonEmpty = false;
    var headerSkipped = false;

    for (var i = 0; i < lines.length; i++) {
      final lineNumber = i + 1;
      final trimmed = lines[i].trim();
      if (trimmed.isEmpty) continue;

      final cols = _splitColumns(trimmed);
      if (!checkedFirstNonEmpty) {
        checkedFirstNonEmpty = true;
        if (_isHeaderRow(cols)) {
          headerSkipped = true;
          continue;
        }
      }

      if (cols.length != 4) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason:
                'Expected 4 columns (cropId, cityId, yyyy-MM-dd, price), found ${cols.length}.',
          ),
        );
        continue;
      }

      final cropId = cols[0].toLowerCase();
      final cityId = cols[1].toLowerCase();
      final dateStr = cols[2];
      final priceStr = cols[3];

      if (!validCrops.contains(cropId)) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason: 'Unknown cropId "${cols[0]}".',
          ),
        );
        continue;
      }

      if (!validCities.contains(cityId)) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason: 'Unknown cityId "${cols[1]}".',
          ),
        );
        continue;
      }

      final parsedDate = _parseStrictIsoDate(dateStr);
      if (parsedDate == null) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason: 'Invalid date "$dateStr" (expected valid yyyy-MM-dd).',
          ),
        );
        continue;
      }

      if (parsedDate.isAfter(todayKarachi)) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason: 'Future date "$dateStr" is not allowed.',
          ),
        );
        continue;
      }

      final parsedPrice = int.tryParse(priceStr);
      if (parsedPrice == null ||
          parsedPrice < minPricePkr ||
          parsedPrice > maxPricePkr) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason:
                'Price "$priceStr" must be a whole integer between $minPricePkr and $maxPricePkr.',
          ),
        );
        continue;
      }

      final row = MandiBulkPasteRow(
        lineNumber: lineNumber,
        cropId: cropId,
        cityId: cityId,
        date: dateStr,
        pricePerMaund: parsedPrice,
      );

      final earlierLine = seenDocLines[row.docId];
      if (earlierLine != null) {
        errors.add(
          MandiBulkPasteRowError(
            lineNumber: lineNumber,
            rawLine: trimmed,
            reason:
                'Duplicate entry for $cropId / $cityId on $dateStr (already on line $earlierLine).',
          ),
        );
        continue;
      }

      seenDocLines[row.docId] = lineNumber;
      validRows.add(row);
    }

    return MandiBulkPasteParseResult(
      validRows: List<MandiBulkPasteRow>.unmodifiable(validRows),
      errors: List<MandiBulkPasteRowError>.unmodifiable(errors),
      headerSkipped: headerSkipped,
    );
  }

  /// Evaluates valid parsed rows against existing store entries and >30% jump threshold.
  static MandiBulkPastePreview buildPreview({
    required MandiBulkPasteParseResult parseResult,
    required Set<String> existingDocIds,
    required Map<String, List<MandiPriceEntry>> existingEntriesByPair,
    required bool overwriteExisting,
  }) {
    final writeableByPair = <String, List<MandiBulkPasteRow>>{};
    for (final row in parseResult.validRows) {
      final exists = existingDocIds.contains(row.docId);
      if (!exists || overwriteExisting) {
        writeableByPair.putIfAbsent(row.pairKey, () => []).add(row);
      }
    }

    // Build chronological price history per pair so earlier pasted rows also inform jumps.
    final prevPriceByDocId = <String, int?>{};
    for (final entry in writeableByPair.entries) {
      final pairKey = entry.key;
      final existing = existingEntriesByPair[pairKey] ?? const [];
      final timeline = <({String date, int price, bool fromBatch})>[
        for (final item in existing)
          (date: item.date, price: item.pricePerMaund, fromBatch: false),
      ];

      final sortedBatchRows = List<MandiBulkPasteRow>.from(entry.value)
        ..sort((a, b) => a.date.compareTo(b.date));

      for (final batchRow in sortedBatchRows) {
        if (overwriteExisting) {
          timeline.removeWhere((t) => !t.fromBatch && t.date == batchRow.date);
        }
        String? bestPrevDate;
        int? bestPrevPrice;
        for (final point in timeline) {
          if (point.date.compareTo(batchRow.date) < 0 &&
              (bestPrevDate == null ||
                  point.date.compareTo(bestPrevDate) >= 0)) {
            bestPrevDate = point.date;
            bestPrevPrice = point.price;
          }
        }
        prevPriceByDocId[batchRow.docId] = bestPrevPrice;
        timeline.add(
          (date: batchRow.date, price: batchRow.pricePerMaund, fromBatch: true),
        );
      }
    }

    final previewRows = <MandiBulkPastePreviewRow>[];
    final largeJumpRows = <MandiBulkPastePreviewRow>[];
    var toCreate = 0;
    var toOverwrite = 0;
    var skipExisting = 0;

    for (final row in parseResult.validRows) {
      final exists = existingDocIds.contains(row.docId);
      final willSkip = exists && !overwriteExisting;
      final willOverwrite = exists && overwriteExisting;

      if (willSkip) {
        skipExisting += 1;
      } else if (willOverwrite) {
        toOverwrite += 1;
      } else {
        toCreate += 1;
      }

      final prevPrice = willSkip ? null : prevPriceByDocId[row.docId];
      double? jumpPct;
      if (prevPrice != null && prevPrice > 0) {
        jumpPct = ((row.pricePerMaund - prevPrice).abs() / prevPrice) * 100.0;
      }

      final item = MandiBulkPastePreviewRow(
        row: row,
        existsInStore: exists,
        willSkipExisting: willSkip,
        willOverwrite: willOverwrite,
        previousPrice: prevPrice,
        jumpPercent: jumpPct,
      );
      previewRows.add(item);
      if (item.exceedsJumpThreshold) {
        largeJumpRows.add(item);
      }
    }

    return MandiBulkPastePreview(
      parseResult: parseResult,
      rows: List<MandiBulkPastePreviewRow>.unmodifiable(previewRows),
      toCreateCount: toCreate,
      toOverwriteCount: toOverwrite,
      skipExistingCount: skipExisting,
      largeJumpRows: List<MandiBulkPastePreviewRow>.unmodifiable(largeJumpRows),
    );
  }

  static List<String> _splitColumns(String line) {
    final separator = line.contains('\t') ? '\t' : ',';
    return line.split(separator).map((part) => part.trim()).toList();
  }

  static bool _isHeaderRow(List<String> cols) {
    if (cols.length != 4) return false;
    final c0 = cols[0].toLowerCase();
    final c1 = cols[1].toLowerCase();
    final c2 = cols[2].toLowerCase();
    final c3 = cols[3].toLowerCase();
    return _headerCol0.contains(c0) &&
        _headerCol1.contains(c1) &&
        (_headerCol2.contains(c2) || _headerCol3.contains(c3));
  }

  static DateTime? _parseStrictIsoDate(String raw) {
    final match = _isoDateRegex.firstMatch(raw);
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final parsed = DateTime.utc(y, m, d);
    if (parsed.year != y || parsed.month != m || parsed.day != d) {
      return null;
    }
    return parsed;
  }
}
