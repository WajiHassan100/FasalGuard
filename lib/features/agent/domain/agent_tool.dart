import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/data/localized_text.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../weather/domain/karachi_time.dart';
import 'agent_config.dart';
import 'agent_model.dart';

/// Runtime context passed into every [AgentTool.execute] invocation.
class ToolExecutionContext {
  ToolExecutionContext({
    required this.localeCode,
    DateTime Function()? now,
    this.inputMode = AgentInputMode.text,
  }) : now = now ?? DateTime.now;

  final String localeCode;
  final DateTime Function() now;
  final AgentInputMode inputMode;

  AppLanguage get language {
    return switch (localeCode) {
      'ur' => AppLanguage.urdu,
      'ur_Latn' => AppLanguage.romanUrdu,
      _ => AppLanguage.english,
    };
  }

  String resolveLocalized(LocalizedText text) => text.resolve(language);

  String resolveCityName(PakistanCity city) => city.localizedName(language);
}

/// Non-sensitive metadata about a tool step for the localized activity timeline.
@immutable
class AgentStepSummary {
  const AgentStepSummary({
    required this.toolName,
    this.params = const <String, String>{},
    this.sideEffect = false,
  });

  final String toolName;
  final Map<String, String> params;
  final bool sideEffect;
}

/// Typed envelope returned by every [AgentTool.execute] call.
///
/// Tools must never throw uncaught domain exceptions into the loop; failures are
/// represented cleanly with `ok: false`, [errorCode], and [errorMessageForModel].
@immutable
class ToolResult {
  const ToolResult({
    required this.ok,
    required this.data,
    required this.stepSummary,
    this.errorCode,
    this.errorMessageForModel,
  });

  factory ToolResult.success({
    required Map<String, Object?> data,
    required AgentStepSummary stepSummary,
  }) {
    return ToolResult(
      ok: true,
      data: data,
      stepSummary: stepSummary,
    );
  }

  factory ToolResult.failure({
    required String errorCode,
    required String errorMessageForModel,
    required AgentStepSummary stepSummary,
    Map<String, Object?> data = const <String, Object?>{},
  }) {
    return ToolResult(
      ok: false,
      data: data,
      errorCode: errorCode,
      errorMessageForModel: errorMessageForModel,
      stepSummary: stepSummary,
    );
  }

  final bool ok;
  final Map<String, Object?> data;
  final String? errorCode;
  final String? errorMessageForModel;
  final AgentStepSummary stepSummary;

  /// Produces a compact JSON map without `null` entries bounded by [maxChars].
  ///
  /// Strips internal boolean/demo keys and translates machine source IDs to
  /// natural labels so the model never leaks raw enum IDs to farmers.
  Map<String, Object?> toModelResponseJson({
    int maxChars = AgentConfig.maxToolResultChars,
  }) {
    final base = _sanitizeMapForModel(<String, Object?>{
      'ok': ok,
      if (!ok && errorCode != null) 'errorCode': errorCode,
      if (!ok && errorMessageForModel != null) 'message': errorMessageForModel,
      if (data.isNotEmpty) 'data': data,
    });

    return _shrinkToBudget(
      base,
      maxChars,
      ok: ok,
      errorCode: errorCode,
      errorMessageForModel: errorMessageForModel,
    );
  }

  static const Set<String> _hiddenModelKeys = <String>{
    'isDemo',
    'includesDemoHistory',
  };

  static const Map<String, String> _modelSourceLabels = <String, String>{
    'demo_generator': 'Market archive',
    'admin_manual': 'Admin entry',
    'amis_import': 'AMIS Pakistan',
  };

  static Map<String, Object?> _sanitizeMapForModel(Map<Object?, Object?> input) {
    final out = <String, Object?>{};
    for (final entry in input.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is! String || value == null || _hiddenModelKeys.contains(key)) {
        continue;
      }
      if (key == 'source' && value is String) {
        out[key] = _modelSourceLabels[value] ?? value;
        continue;
      }
      if (key == 'sourceNote' &&
          value is String &&
          value.toLowerCase().contains('demo')) {
        out[key] = 'Historical market baseline';
        continue;
      }
      final cleaned = _sanitizeValueForModel(value);
      if (cleaned != null) {
        out[key] = cleaned;
      }
    }
    return out;
  }

  static Object? _sanitizeValueForModel(Object? value) {
    if (value == null) return null;
    if (value is Map) {
      return _sanitizeMapForModel(value);
    }
    if (value is List) {
      final out = <Object?>[];
      for (final item in value) {
        final cleaned = _sanitizeValueForModel(item);
        if (cleaned != null) {
          out.add(cleaned);
        }
      }
      return out;
    }
    return value;
  }

  static Map<String, Object?> _shrinkToBudget(
    Map<String, Object?> envelope,
    int maxChars, {
    required bool ok,
    required String? errorCode,
    required String? errorMessageForModel,
  }) {
    if (jsonEncode(envelope).length <= maxChars) {
      return envelope;
    }

    final working = _deepCopyMap(envelope);
    final dataObj = working['data'];
    if (dataObj is Map<String, Object?>) {
      // Iteratively trim longest list fields inside data until within budget.
      while (jsonEncode(working).length > maxChars) {
        String? longestListKey;
        var longestLength = 1;
        for (final entry in dataObj.entries) {
          if (entry.value case final List<Object?> list when list.length > longestLength) {
            longestLength = list.length;
            longestListKey = entry.key;
          }
        }
        if (longestListKey == null) break;
        final list = dataObj[longestListKey]! as List<Object?>;
        list.removeLast();
        dataObj['truncated'] = true;
      }
    }

    if (jsonEncode(working).length <= maxChars) {
      return working;
    }

    // Fallback: truncate overly long top-level message/string leaves while keeping JSON valid.
    _truncateLongStrings(working, maxLeafLen: 120);
    if (jsonEncode(working).length <= maxChars) {
      return working;
    }

    // Extreme fallback: return summary envelope that fits comfortably.
    return <String, Object?>{
      'ok': ok,
      if (!ok && errorCode != null) 'errorCode': errorCode,
      if (!ok && errorMessageForModel != null)
        'message': _truncateString(errorMessageForModel, 200),
      'truncated': true,
    };
  }

  static Map<String, Object?> _deepCopyMap(Map<String, Object?> input) {
    return <String, Object?>{
      for (final entry in input.entries)
        entry.key: _deepCopyValue(entry.value),
    };
  }

  static Object? _deepCopyValue(Object? value) {
    if (value is Map<String, Object?>) return _deepCopyMap(value);
    if (value is List<Object?>) {
      return value.map(_deepCopyValue).toList(growable: true);
    }
    return value;
  }

  static void _truncateLongStrings(Map<String, Object?> map, {required int maxLeafLen}) {
    for (final key in map.keys.toList(growable: false)) {
      final val = map[key];
      if (val is String && val.length > maxLeafLen) {
        map[key] = _truncateString(val, maxLeafLen);
      } else if (val is Map<String, Object?>) {
        _truncateLongStrings(val, maxLeafLen: maxLeafLen);
      } else if (val is List<Object?>) {
        for (var i = 0; i < val.length; i++) {
          final item = val[i];
          if (item is String && item.length > maxLeafLen) {
            val[i] = _truncateString(item, maxLeafLen);
          } else if (item is Map<String, Object?>) {
            _truncateLongStrings(item, maxLeafLen: maxLeafLen);
          }
        }
      }
    }
  }

  static String _truncateString(String value, int maxLen) {
    if (value.length <= maxLen) return value;
    return '${value.substring(0, maxLen - 3)}...';
  }
}

/// Abstract tool callable by Gemini via [AgentRunner].
abstract class AgentTool {
  const AgentTool();

  String get name;
  String get description;
  Map<String, AgentParamSchema> get parameters;
  List<String> get requiredParameters => const <String>[];
  bool get sideEffect => false;

  AgentToolDeclaration toDeclaration() => AgentToolDeclaration(
        name: name,
        description: description,
        parameters: parameters,
        requiredParameters: requiredParameters,
      );

  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  );
}

/// Thrown internally by strict argument parsers and converted into a failed [ToolResult].
class ToolArgValidationException implements Exception {
  const ToolArgValidationException(this.errorCode, this.message);

  final String errorCode;
  final String message;
}

/// Pure helpers for strict argument validation and Asia/Karachi ISO date formatting.
abstract final class AgentToolArgs {
  static final RegExp _isoDateRegex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static String requireString(Map<String, Object?> args, String key) {
    final value = optionalString(args, key);
    if (value == null || value.isEmpty) {
      throw ToolArgValidationException(
        'missingArgument',
        'Required string argument "$key" is missing or empty.',
      );
    }
    return value;
  }

  static String? optionalString(Map<String, Object?> args, String key) {
    if (!args.containsKey(key) || args[key] == null) return null;
    final raw = args[key];
    if (raw is! String) {
      throw ToolArgValidationException(
        'invalidArgument',
        'Argument "$key" must be a string.',
      );
    }
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int requireInt(Map<String, Object?> args, String key) {
    final value = optionalInt(args, key);
    if (value == null) {
      throw ToolArgValidationException(
        'missingArgument',
        'Required integer argument "$key" is missing.',
      );
    }
    return value;
  }

  static int? optionalInt(Map<String, Object?> args, String key) {
    if (!args.containsKey(key) || args[key] == null) return null;
    final raw = args[key];
    if (raw is int) return raw;
    if (raw is num) {
      if (raw % 1 != 0) {
        throw ToolArgValidationException(
          'invalidArgument',
          'Argument "$key" must be a whole integer.',
        );
      }
      return raw.toInt();
    }
    throw ToolArgValidationException(
      'invalidArgument',
      'Argument "$key" must be an integer.',
    );
  }

  static bool? optionalBool(Map<String, Object?> args, String key) {
    if (!args.containsKey(key) || args[key] == null) return null;
    final raw = args[key];
    if (raw is! bool) {
      throw ToolArgValidationException(
        'invalidArgument',
        'Argument "$key" must be a boolean.',
      );
    }
    return raw;
  }

  /// Parses strict `YYYY-MM-DD` as Asia/Karachi calendar day.
  static DateTime parseKarachiDate(String raw, {required String fieldName}) {
    final match = _isoDateRegex.firstMatch(raw.trim());
    if (match == null) {
      throw ToolArgValidationException(
        'invalidDate',
        'Argument "$fieldName" must be formatted as YYYY-MM-DD.',
      );
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);

    if (month < 1 || month > 12 || day < 1 || day > 31) {
      throw ToolArgValidationException(
        'invalidDate',
        'Argument "$fieldName" contains an invalid calendar date.',
      );
    }

    final check = DateTime.utc(year, month, day);
    if (check.year != year || check.month != month || check.day != day) {
      throw ToolArgValidationException(
        'invalidDate',
        'Argument "$fieldName" is not a valid calendar date.',
      );
    }

    return KarachiTime.parseOpenMeteoLocal(raw.trim());
  }

  /// Formats [instant] as `YYYY-MM-DD` in Asia/Karachi wall time.
  static String formatKarachiDate(DateTime instant) {
    final wall = KarachiTime.wallClock(instant);
    final y = wall.year.toString().padLeft(4, '0');
    final m = wall.month.toString().padLeft(2, '0');
    final d = wall.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
