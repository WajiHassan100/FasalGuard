import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/domain/number_guard.dart';
import 'package:fasalguard/features/voice/domain/silence_detector.dart';
import 'package:fasalguard/features/voice/domain/speech_output.dart';
import 'package:fasalguard/features/voice/domain/speech_transcriber.dart';
import 'package:fasalguard/features/voice/domain/voice_rules.dart';

void main() {
  group('SilenceDetector', () {
    final t0 = DateTime.utc(2026, 12, 18, 10, 0, 0);

    void feedRange(
      SilenceDetector detector, {
      required int startMs,
      required int endMs,
      required double dbfs,
      int stepMs = 100,
    }) {
      for (var ms = startMs; ms <= endMs; ms += stepMs) {
        detector.addSample(dbfs, t0.add(Duration(milliseconds: ms)));
      }
    }

    test('calibrates ambient floor and does NOT end during a 1.5 s thinking pause', () {
      final detector = SilenceDetector(
        silenceTimeout: VoiceRules.defaultSilenceTimeout, // 2.0 s
      );

      // 0..400 ms quiet ambient room (-52 dBFS)
      feedRange(detector, startMs: 0, endMs: 400, dbfs: -52.0);
      expect(detector.currentSnapshot.stage, SilenceStage.waitingForSpeech);

      // 500..1200 ms speech (-24 dBFS, well above -52 + 11 = -41 dBFS)
      feedRange(detector, startMs: 500, endMs: 1200, dbfs: -24.0);
      expect(detector.currentSnapshot.stage, SilenceStage.speaking);
      expect(detector.currentSnapshot.hasValidSpeech, isTrue);

      // 1300..2800 ms pause (1.5 s of silence < 2.0 s timeout)
      feedRange(detector, startMs: 1300, endMs: 2800, dbfs: -52.0);
      expect(detector.currentSnapshot.stage, SilenceStage.silenceAfterSpeech);
      expect(detector.currentSnapshot.isEnded, isFalse);

      // Resume speaking at 2900 ms: countdown must cancel cleanly back to speaking.
      final resumed = detector.addSample(
        -22.0,
        t0.add(const Duration(milliseconds: 2900)),
      );
      expect(resumed.stage, SilenceStage.speaking);
      expect(resumed.isEnded, isFalse);
      expect(resumed.countdownProgress, 0.0);
    });

    test('auto-ends after 2.1 s of silence following valid speech', () {
      final detector = SilenceDetector(
        silenceTimeout: VoiceRules.defaultSilenceTimeout,
      );

      feedRange(detector, startMs: 0, endMs: 400, dbfs: -50.0);
      feedRange(detector, startMs: 500, endMs: 1100, dbfs: -20.0);
      // Pause starts at 1200 ms -> after 2.1 s (at 3300 ms) should end
      feedRange(detector, startMs: 1200, endMs: 3300, dbfs: -50.0);

      final snap = detector.currentSnapshot;
      expect(snap.isEnded, isTrue);
      expect(snap.endReason, SilenceEndReason.silenceTimeout);
      expect(snap.hasValidSpeech, isTrue);
    });

    test('respects configured 1.5 s and 3.0 s silence timeouts', () {
      final fast = SilenceDetector(
        silenceTimeout: VoiceRules.shortSilenceTimeout,
      );
      feedRange(fast, startMs: 0, endMs: 400, dbfs: -50.0);
      feedRange(fast, startMs: 500, endMs: 1100, dbfs: -20.0);
      feedRange(fast, startMs: 1200, endMs: 2800, dbfs: -50.0);
      expect(fast.currentSnapshot.isEnded, isTrue);
      expect(fast.currentSnapshot.endReason, SilenceEndReason.silenceTimeout);

      final patient = SilenceDetector(
        silenceTimeout: VoiceRules.longSilenceTimeout,
      );
      feedRange(patient, startMs: 0, endMs: 400, dbfs: -50.0);
      feedRange(patient, startMs: 500, endMs: 1100, dbfs: -20.0);
      feedRange(patient, startMs: 1200, endMs: 3500, dbfs: -50.0); // 2.3 s pause
      expect(patient.currentSnapshot.isEnded, isFalse);

      feedRange(patient, startMs: 3600, endMs: 4300, dbfs: -50.0); // > 3.0 s
      expect(patient.currentSnapshot.isEnded, isTrue);
      expect(patient.currentSnapshot.endReason, SilenceEndReason.silenceTimeout);
    });

    test('adapts threshold in noisy environment without false speech trigger', () {
      final detector = SilenceDetector();
      // High ambient floor: -30 dBFS background tractor/wind noise.
      // Start threshold will be -30 + 11 = -19 dBFS.
      feedRange(detector, startMs: 0, endMs: 400, dbfs: -30.0);
      feedRange(detector, startMs: 500, endMs: 2000, dbfs: -26.0);
      expect(detector.currentSnapshot.stage, SilenceStage.waitingForSpeech);

      // Actual farmer voice (-12 dBFS > -19 dBFS) triggers speaking.
      final snap = detector.addSample(
        -12.0,
        t0.add(const Duration(milliseconds: 2100)),
      );
      expect(snap.stage, SilenceStage.speaking);
    });

    test('ends cleanly with noSpeech after 8 s when farmer never speaks', () {
      final detector = SilenceDetector();
      feedRange(detector, startMs: 0, endMs: 8100, dbfs: -54.0, stepMs: 200);

      expect(detector.currentSnapshot.isEnded, isTrue);
      expect(detector.currentSnapshot.endReason, SilenceEndReason.noSpeech);
      expect(detector.currentSnapshot.hasValidSpeech, isFalse);
    });

    test('marks brief cough/tap under 0.4 s as tooShort', () {
      final detector = SilenceDetector();
      feedRange(detector, startMs: 0, endMs: 400, dbfs: -54.0);
      // Only 200 ms speech blip (500..600 ms) -> < 400 ms minimum
      feedRange(detector, startMs: 500, endMs: 600, dbfs: -18.0);
      feedRange(detector, startMs: 700, endMs: 2900, dbfs: -54.0);

      expect(detector.currentSnapshot.isEnded, isTrue);
      expect(detector.currentSnapshot.endReason, SilenceEndReason.tooShort);
      expect(detector.currentSnapshot.hasValidSpeech, isFalse);
    });

    test('caps recording at 60 s maxDuration', () {
      final detector = SilenceDetector();
      feedRange(detector, startMs: 0, endMs: 400, dbfs: -55.0);
      feedRange(detector, startMs: 500, endMs: 60100, dbfs: -20.0, stepMs: 500);

      expect(detector.currentSnapshot.isEnded, isTrue);
      expect(detector.currentSnapshot.endReason, SilenceEndReason.maxDuration);
      expect(detector.currentSnapshot.hasValidSpeech, isTrue);
    });

    test('manual-only mode never auto-stops on silence and stops only manually', () {
      final detector = SilenceDetector(silenceTimeout: null);
      feedRange(detector, startMs: 0, endMs: 400, dbfs: -55.0);
      feedRange(detector, startMs: 500, endMs: 1200, dbfs: -20.0);
      feedRange(detector, startMs: 1300, endMs: 6500, dbfs: -55.0);

      expect(detector.currentSnapshot.isEnded, isFalse);
      expect(detector.currentSnapshot.stage, SilenceStage.silenceAfterSpeech);

      final stopped = detector.stopManually();
      expect(stopped.isEnded, isTrue);
      expect(stopped.endReason, SilenceEndReason.manualStop);
      expect(stopped.hasValidSpeech, isTrue);
    });

    test('does not poison noise floor when farmer speaks inside opening 400 ms', () {
      final detector = SilenceDetector();
      // Opening 0..100 ms quiet room, then farmer starts talking at 200 ms.
      feedRange(detector, startMs: 0, endMs: 100, dbfs: -52.0);
      feedRange(detector, startMs: 200, endMs: 700, dbfs: -24.0);

      expect(detector.currentSnapshot.stage, SilenceStage.speaking);
      expect(detector.currentSnapshot.noiseFloorDb, -52.0);
      expect(detector.currentSnapshot.hasValidSpeech, isTrue);
    });

    test('picks up softer conversational speech (+8 dB) cleanly', () {
      final detector = SilenceDetector();
      feedRange(detector, startMs: 0, endMs: 400, dbfs: -48.0);
      feedRange(detector, startMs: 500, endMs: 1000, dbfs: -40.0);

      expect(detector.currentSnapshot.stage, SilenceStage.speaking);
      expect(detector.currentSnapshot.hasValidSpeech, isTrue);
    });

    test('recovers downward from an opening hardware mic pop', () {
      final detector = SilenceDetector();
      detector.addSample(-18.0, t0);
      feedRange(detector, startMs: 100, endMs: 400, dbfs: -52.0);
      expect(detector.currentSnapshot.noiseFloorDb, -52.0);

      // Even moderate voice after calibration (-36 dBFS) triggers immediately.
      feedRange(detector, startMs: 500, endMs: 900, dbfs: -36.0);
      expect(detector.currentSnapshot.stage, SilenceStage.speaking);
    });
  });

  group('TranscriptionResult, Reply Locale, and SpeechSanitizer', () {
    test('parses valid structured JSON and extracts fenced JSON', () {
      final clean = TranscriptionResult.fromModelJson(
        '{"transcript":"ملتان میں گندم کا ریٹ کیا ہے","isSpeech":true,"language":"ur","unclear":false}',
      );
      expect(clean.isUsable, isTrue);
      expect(clean.language, DetectedSpeechLanguage.ur);
      expect(clean.transcript, 'ملتان میں گندم کا ریٹ کیا ہے');

      final wrapped = TranscriptionResult.fromModelJson(
        '```json\n{"transcript":"  ","isSpeech":false,"language":"unknown","unclear":true}\n```',
      );
      expect(wrapped.isUsable, isFalse);
    });

    test('throws invalidResponse AgentError on malformed transcription JSON', () {
      expect(
        () => TranscriptionResult.fromModelJson('not json at all'),
        throwsA(
          isA<AgentError>().having(
            (e) => e.type,
            'type',
            AgentErrorType.invalidResponse,
          ),
        ),
      );
    });

    test('maps Roman Urdu UI to Urdu script reply locale for TTS alignment', () {
      expect(resolveVoiceReplyLocaleCode(AppLanguage.english), 'en');
      expect(resolveVoiceReplyLocaleCode(AppLanguage.urdu), 'ur');
      expect(resolveVoiceReplyLocaleCode(AppLanguage.romanUrdu), 'ur');
    });

    test('SpeechTextSanitizer strips markdown, URLs, and emojis cleanly', () {
      final sanitized = SpeechTextSanitizer.sanitize(
        '## **Wheat Update** 🌾\n- Rate is Rs 3850 in Multan\nhttps://example.com',
      );
      expect(sanitized, 'Wheat Update Rate is Rs 3850 in Multan');
    });
  });

  group('NumberGuard spoken units in EN, UR, and Roman Urdu', () {
    final toolData = <Map<String, Object?>>[
      <String, Object?>{
        'pricePerMaund': 3850,
        'dosagePerAcreAmount': 250,
        'waterPerAcreLitres': 120,
        'precipitationProbability': 15,
      },
    ];

    test('accepts grounded numbers with spoken units in EN, Urdu, and Roman Urdu', () {
      final en = NumberGuard.check(
        responseText:
            'Wheat is 3850 rupees per maund and rain chance is 15 percent.',
        toolOutputs: toolData,
        userText: 'check wheat price',
      );
      expect(en.isGrounded, isTrue);

      final ur = NumberGuard.check(
        responseText:
            'گندم کا ریٹ 3850 روپے فی من ہے اور دوا کی مقدار 250 ملی لیٹر اور 120 لیٹر پانی ہے۔',
        toolOutputs: toolData,
        userText: 'گندم کا ریٹ',
      );
      expect(ur.isGrounded, isTrue);

      final urLatn = NumberGuard.check(
        responseText:
            'Gandum 3850 rupay mann hai, 250 millilitres dawa aur barish 15 fisad hai.',
        toolOutputs: toolData,
        userText: 'gandum rate',
      );
      expect(urLatn.isGrounded, isTrue);
    });

    test('flags invented spoken-unit numbers across EN, Urdu, and Roman Urdu', () {
      final badEn = NumberGuard.check(
        responseText: 'Spray 500 millilitres at Rs 4200 per maund.',
        toolOutputs: toolData,
        userText: 'spray kitni dalen',
      );
      expect(badEn.isGrounded, isFalse);
      expect(badEn.unverifiedTokens.length, 2);

      final badUr = NumberGuard.check(
        responseText: 'آج ریٹ 4900 روپے اور مقدار 600 ملی لیٹر اور امکان 80 فیصد ہے۔',
        toolOutputs: toolData,
        userText: 'سوال',
      );
      expect(badUr.isGrounded, isFalse);
      expect(badUr.unverifiedTokens.length, 3);

      final badRoman = NumberGuard.check(
        responseText: 'Aap 750 millilitres dawa aur 4999 rupay lagayein.',
        toolOutputs: toolData,
        userText: 'sawal',
      );
      expect(badRoman.isGrounded, isFalse);
      expect(badRoman.unverifiedTokens.length, 2);
    });
  });
}
