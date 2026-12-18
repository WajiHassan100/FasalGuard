import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'voice_rules.dart';

/// User-selectable pause timeout before voice capture auto-submits.
enum SilenceTimeoutOption {
  sec15('sec15', VoiceRules.shortSilenceTimeout),
  sec20('sec20', VoiceRules.defaultSilenceTimeout),
  sec30('sec30', VoiceRules.longSilenceTimeout),
  manual('manual', null);

  const SilenceTimeoutOption(this.id, this.duration);

  final String id;
  final Duration? duration;

  static SilenceTimeoutOption fromId(String? raw) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    return SilenceTimeoutOption.sec20;
  }
}

/// Text-to-speech playback speed preset.
enum TtsSpeedOption {
  slow('slow', VoiceRules.ttsSlowRate),
  normal('normal', VoiceRules.ttsNormalRate);

  const TtsSpeedOption(this.id, this.rate);

  final String id;
  final double rate;

  static TtsSpeedOption fromId(String? raw) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    return TtsSpeedOption.normal;
  }
}

/// Preferred spoken Urdu synthesis mode.
enum VoiceQualityOption {
  betterOnline('better_online'),
  phoneVoice('phone_voice');

  const VoiceQualityOption(this.id);

  final String id;

  static VoiceQualityOption fromId(String? raw) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    return VoiceQualityOption.betterOnline;
  }
}

/// Persisted farmer preferences and privacy disclosure flag for Voice Assistant.
@immutable
class VoiceSettings {
  const VoiceSettings({
    this.silenceTimeout = SilenceTimeoutOption.sec20,
    this.autoSpeakVoiceReplies = true,
    this.speechSpeed = TtsSpeedOption.normal,
    this.voiceQuality = VoiceQualityOption.betterOnline,
    this.voiceConsentAccepted = false,
  });

  final SilenceTimeoutOption silenceTimeout;
  final bool autoSpeakVoiceReplies;
  final TtsSpeedOption speechSpeed;
  final VoiceQualityOption voiceQuality;
  final bool voiceConsentAccepted;

  VoiceSettings copyWith({
    SilenceTimeoutOption? silenceTimeout,
    bool? autoSpeakVoiceReplies,
    TtsSpeedOption? speechSpeed,
    VoiceQualityOption? voiceQuality,
    bool? voiceConsentAccepted,
  }) {
    return VoiceSettings(
      silenceTimeout: silenceTimeout ?? this.silenceTimeout,
      autoSpeakVoiceReplies:
          autoSpeakVoiceReplies ?? this.autoSpeakVoiceReplies,
      speechSpeed: speechSpeed ?? this.speechSpeed,
      voiceQuality: voiceQuality ?? this.voiceQuality,
      voiceConsentAccepted: voiceConsentAccepted ?? this.voiceConsentAccepted,
    );
  }
}

/// Persists [VoiceSettings] cleanly in [SharedPreferences].
class VoiceSettingsStore {
  const VoiceSettingsStore(this._prefs);

  static const String keySilenceTimeout = 'voice_silence_timeout';
  static const String keyAutoSpeak = 'voice_auto_speak';
  static const String keySpeechSpeed = 'voice_speech_speed';
  static const String keyVoiceQuality = 'voice_quality';
  static const String keyVoiceConsent = 'voice_privacy_consent_accepted';
  static const String keyMicAskedBefore = 'voice_mic_asked_before';

  final SharedPreferences? _prefs;

  VoiceSettings load() {
    final prefs = _prefs;
    if (prefs == null) return const VoiceSettings();
    return VoiceSettings(
      silenceTimeout: SilenceTimeoutOption.fromId(
        prefs.getString(keySilenceTimeout),
      ),
      autoSpeakVoiceReplies: prefs.getBool(keyAutoSpeak) ?? true,
      speechSpeed: TtsSpeedOption.fromId(prefs.getString(keySpeechSpeed)),
      voiceQuality: VoiceQualityOption.fromId(
        prefs.getString(keyVoiceQuality),
      ),
      voiceConsentAccepted: prefs.getBool(keyVoiceConsent) ?? false,
    );
  }

  Future<void> save(VoiceSettings settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(keySilenceTimeout, settings.silenceTimeout.id);
    await prefs.setBool(keyAutoSpeak, settings.autoSpeakVoiceReplies);
    await prefs.setString(keySpeechSpeed, settings.speechSpeed.id);
    await prefs.setString(keyVoiceQuality, settings.voiceQuality.id);
    await prefs.setBool(keyVoiceConsent, settings.voiceConsentAccepted);
  }

  bool wasMicPermissionAsked() => _prefs?.getBool(keyMicAskedBefore) ?? false;

  Future<void> markMicPermissionAsked() async {
    await _prefs?.setBool(keyMicAskedBefore, true);
  }
}
