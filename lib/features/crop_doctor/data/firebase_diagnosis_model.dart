import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../agent/data/firebase_ai_helpers.dart';
import '../../agent/domain/agent_config.dart';
import '../../diseases/domain/disease.dart';
import '../domain/diagnosis_model.dart';
import '../domain/diagnosis_rules.dart';

/// Closed-set multimodal leaf classifier backed by Firebase AI Logic (`firebase_ai`).
class FirebaseDiagnosisModel implements DiagnosisModel {
  FirebaseDiagnosisModel({
    FirebaseAI? firebaseAI,
    http.Client? httpClient,
    this.modelName = AgentConfig.modelName,
  }) : _firebaseAI = firebaseAI ?? FirebaseAI.googleAI(),
       _httpClient = wrapDebugHttpTimingClient(httpClient);

  final FirebaseAI _firebaseAI;
  final http.Client? _httpClient;
  final String modelName;

  @override
  Future<RawDiagnosisOutput> classifyLeaf({
    required Uint8List imageBytes,
    required String mimeType,
    required String cropId,
    required List<String> allowedLabels,
    required List<Disease> candidateDiseases,
  }) async {
    final closedLabels = DiagnosisRules.closedAllowedLabels(allowedLabels);
    final responseSchema = Schema.object(
      properties: <String, Schema>{
        'label': Schema.enumString(
          enumValues: closedLabels,
          description:
              'Closed-set classification label for the crop leaf, or healthy/unknown.',
        ),
        'confidence': Schema.number(
          minimum: 0,
          maximum: 1,
          description: 'Self-assessed probability between 0.0 and 1.0.',
        ),
        'severity': Schema.enumString(
          enumValues: const <String>['low', 'medium', 'high'],
          description: 'Estimated visual symptom severity.',
        ),
        'photoQuality': Schema.enumString(
          enumValues: const <String>['good', 'poor'],
          description:
              'Whether the photo is sharp, well-lit, and shows the leaf clearly.',
        ),
        'isPlantLeaf': Schema.boolean(
          description: 'True only if the photo clearly depicts plant leaves/foliage.',
        ),
      },
    );

    final model = _firebaseAI.generativeModel(
      model: modelName,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: responseSchema,
        maxOutputTokens: 512,
      ),
      safetySettings: defaultFirebaseSafetySettings,
      systemInstruction: Content.system(_systemPrompt),
      httpClient: _httpClient,
    );

    final prompt = _buildUserPrompt(
      cropId: cropId,
      candidateDiseases: candidateDiseases,
      closedLabels: closedLabels,
    );

    final sw = kDebugMode ? (Stopwatch()..start()) : null;
    if (kDebugMode) {
      debugPrint(
        '[FirebaseDiagnosis] start model=$modelName crop=$cropId labels=${closedLabels.length} bytes=${imageBytes.length}',
      );
    }

    try {
      final response = await model
          .generateContent(<Content>[
            Content.multi(<Part>[
              TextPart(prompt),
              InlineDataPart(mimeType, imageBytes),
            ]),
          ])
          .timeout(DiagnosisRules.visionTimeout);

      ensureResponseNotBlocked(response);
      final parsed = RawDiagnosisOutput.parseModelJson(response.text);
      if (kDebugMode) {
        debugPrint(
          '[FirebaseDiagnosis] ok ms=${sw!.elapsedMilliseconds} label=${parsed.label} conf=${parsed.confidence.toStringAsFixed(2)} leaf=${parsed.isPlantLeaf} quality=${parsed.photoQuality.id}',
        );
      }
      return parsed;
    } catch (e) {
      throw mapFirebaseExecutionException(e);
    }
  }

  static const String _systemPrompt = '''
You are an agricultural vision classifier for FasalGuard.
Classify ONLY the provided plant image against the allowed closed label list for the specified crop.
Rules:
1. Choose ONLY one label from the enum provided. Never invent labels or disease names.
2. Set isPlantLeaf to false if the photo does not show crop leaves or foliage (for example faces, hands only, walls, receipts, soil only, or unrelated objects).
3. Set photoQuality to "poor" if the leaf is too blurry, too dark, heavily shadowed, overexposed, or too far away to inspect symptoms.
4. Choose "unknown" with lower confidence whenever symptoms are ambiguous, match a condition outside the listed diseases, or cannot be verified clearly. Never guess.
5. Do not recommend medicines, dosages, or prices in JSON.''';

  String _buildUserPrompt({
    required String cropId,
    required List<Disease> candidateDiseases,
    required List<String> closedLabels,
  }) {
    final buffer = StringBuffer()
      ..writeln('Target crop ID: $cropId')
      ..writeln('Allowed disease labels (aiLabel -> English reference only):');
    for (final disease in candidateDiseases) {
      buffer.writeln('- ${disease.aiLabel}: ${disease.names.en}');
    }
    buffer
      ..writeln('- ${DiagnosisRules.healthyLabel}: Leaf appears healthy with no listed disease/pest symptoms')
      ..writeln('- ${DiagnosisRules.unknownLabel}: Unsure, unrelated condition, unclear symptoms, or non-leaf image')
      ..writeln('Closed enum: ${closedLabels.join(', ')}')
      ..writeln('Return valid JSON matching the response schema.');
    return buffer.toString();
  }
}
