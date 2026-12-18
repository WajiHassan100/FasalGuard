import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Result returned by [NumberGuard.check].
@immutable
class NumberGuardResult {
  const NumberGuardResult({
    required this.isGrounded,
    this.unverifiedTokens = const <String>[],
  });

  final bool isGrounded;
  final List<String> unverifiedTokens;
}

/// Pure validator verifying numeric figures carrying prices, measurements, or
/// dosages in an agent reply actually came from tool outputs or user input.
///
/// Harmless small integers without measurement/currency units (such as bullet
/// points, calendar day numbers, or counts) are intentionally permitted.
abstract final class NumberGuard {
  static final RegExp _currencyPrefixPattern = RegExp(
    r'(?:Rs\.?|PKR\b|rupees?\b|rupay\b|rupaiy?e?\b|روپے|روپیہ)\s*([0-9]+(?:\.[0-9]+)?)',
    caseSensitive: false,
  );

  static final RegExp _unitSuffixPattern = RegExp(
    r'([0-9]+(?:\.[0-9]+)?)\s*(?:%|°\s*C\b|°|Rs\.?(?=\s|$|[.,،۔?!])|\b(?:C|ml|mL|g|kg|km/h|km|mm|L|l|PKR|Rs|rupees?|rupay|rupaiy?e?|percent|per\s+cent|fisad|feesad|millilitres?|milliliters?|litres?|liters?|grams?|kilograms?|kilo|millimetres?|millimeters?|kilometres?\s+per\s+hour|kilometers?\s+per\s+hour|kilometres?|kilometers?|degrees?\s+(?:Celsius|centigrade)|degrees?|Celsius|centigrade|maunds?|mann|man|acres?|aikad|ekad)\b|روپے|روپیہ|فیصد|ملی\s*لیٹر|لیٹر|ملی\s*میٹر|کلو\s*گرام|کلومیٹر\s+فی\s+گھنٹہ|کلومیٹر|کلو|گرام|ڈگری\s*(?:سینٹی\s*گریڈ)?|من|ایکڑ)',
    caseSensitive: false,
  );

  static final RegExp _plainNumberPattern = RegExp(r'-?[0-9]+(?:\.[0-9]+)?');
  static final RegExp _commaNumberPattern = RegExp(r'(?<=\d),(?=\d{3}\b)');

  /// Checks whether all currency and unit-bearing numeric figures in
  /// [responseText] exist in [toolOutputs] or [userText].
  static NumberGuardResult check({
    required String responseText,
    required List<Map<String, Object?>> toolOutputs,
    required String userText,
  }) {
    final normalizedReply = normalizeDigitsAndSeparators(responseText);
    final groundPoolText = <String>[
      normalizeDigitsAndSeparators(userText),
      for (final map in toolOutputs)
        normalizeDigitsAndSeparators(jsonEncode(map)),
    ].join('\n');

    final groundedNumbers = _extractAllNumbers(groundPoolText);

    final suspicious = <String>[];
    final matches = <RegExpMatch>[
      ..._currencyPrefixPattern.allMatches(normalizedReply),
      ..._unitSuffixPattern.allMatches(normalizedReply),
    ];

    for (final match in matches) {
      final rawNumberStr = match.group(1);
      if (rawNumberStr == null) continue;
      final value = double.tryParse(rawNumberStr);
      if (value == null) continue;

      if (_matchesGroundedPool(value, groundedNumbers)) {
        continue;
      }

      // Guard against false flags on benign small integers without currency/dosage
      // unless there was a tool output mismatch: currency & unit-bearing values
      // must come from tools or user input, EXCEPT small whole steps <= 10 if no
      // unit is critical? Wait: per M7 policy, ALL currency and listed unit tokens
      // must exist in tool outputs or user input.
      final token = match.group(0)!.trim();
      if (!suspicious.contains(token)) {
        suspicious.add(token);
      }
    }

    return NumberGuardResult(
      isGrounded: suspicious.isEmpty,
      unverifiedTokens: List<String>.unmodifiable(suspicious),
    );
  }

  /// Normalizes Urdu / Arabic-Indic numerals to Western digits and strips
  /// thousands commas inside numbers (`3,800` -> `3800`) and bidi isolates.
  static String normalizeDigitsAndSeparators(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + (rune - 0x06F0));
      } else if (rune == 0x200E ||
          rune == 0x200F ||
          rune == 0x061C ||
          rune == 0x202A ||
          rune == 0x202B ||
          rune == 0x202C) {
        continue;
      } else {
        buffer.writeCharCode(rune);
      }
    }
    var out = buffer.toString();
    while (_commaNumberPattern.hasMatch(out)) {
      out = out.replaceAll(_commaNumberPattern, '');
    }
    return out;
  }

  static List<double> _extractAllNumbers(String text) {
    final out = <double>[];
    for (final match in _plainNumberPattern.allMatches(text)) {
      final parsed = double.tryParse(match.group(0)!);
      if (parsed != null) {
        out.add(parsed);
        out.add(parsed.abs());
      }
    }
    return out;
  }

  static bool _matchesGroundedPool(double candidate, List<double> pool) {
    for (final item in pool) {
      if ((candidate - item).abs() < 0.001) {
        return true;
      }
      // Allow rounded display of continuous metrics (e.g. 28.4 C -> 28 C).
      if (candidate % 1 == 0 && (candidate - item.roundToDouble()).abs() < 0.001 && (item - item.roundToDouble()).abs() <= 0.5) {
        return true;
      }
    }
    return false;
  }
}
