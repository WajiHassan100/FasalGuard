import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/gemini_tts_spike_service.dart';
import '../domain/voice_settings.dart';
import 'voice_providers.dart';

/// Debug-only (`kDebugMode`) interactive screen to test Gemini audio generation
/// on Spark (`FirebaseAI.googleAI()`) and compare Urdu quality against system TTS.
class DebugTtsSpikeScreen extends ConsumerStatefulWidget {
  const DebugTtsSpikeScreen({super.key});

  @override
  ConsumerState<DebugTtsSpikeScreen> createState() =>
      _DebugTtsSpikeScreenState();
}

class _DebugTtsSpikeScreenState extends ConsumerState<DebugTtsSpikeScreen> {
  final GeminiTtsSpikeService _spikeService = GeminiTtsSpikeService();

  String _selectedModelId = GeminiTtsSpikeService.modelCandidates.first.id;
  String _selectedVoice = GeminiTtsSpikeService.prebuiltVoices.first;
  String? _selectedLanguageCode = 'ur-PK';
  int _selectedSentenceIndex = 0;

  bool _isGenerating = false;
  bool _isPlayingSystem = false;
  final List<GeminiTtsSpikeResult> _history = <GeminiTtsSpikeResult>[];

  @override
  void dispose() {
    unawaited(_spikeService.dispose());
    super.dispose();
  }

  TtsSpikeSentence get _activeSentence =>
      GeminiTtsSpikeService.testSentences[_selectedSentenceIndex];

  Future<void> _runGeminiTts() async {
    if (_isGenerating) return;
    setState(() {
      _isGenerating = true;
      _isPlayingSystem = false;
    });
    await ref.read(speechOutputProvider).stop();

    final result = await _spikeService.generateAndPlay(
      sentence: _activeSentence,
      modelId: _selectedModelId,
      voiceName: _selectedVoice,
      languageCode: _selectedLanguageCode,
    );
    if (!mounted) return;
    setState(() {
      _isGenerating = false;
      _history.insert(0, result);
    });
  }

  Future<void> _playSystemTts() async {
    await _spikeService.stopPlayback();
    setState(() => _isPlayingSystem = true);
    final res = await ref.read(speechOutputProvider).speak(
          _activeSentence.text,
          languageCode: _activeSentence.systemTtsLangCode,
          speed: TtsSpeedOption.normal,
        );
    if (!mounted) return;
    if (!res.started) {
      setState(() => _isPlayingSystem = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              res.missingUrduVoice
                  ? 'System Urdu TTS is missing on this device.'
                  : 'System TTS failed to start.',
            ),
          ),
        );
    }
  }

  Future<void> _stopAll() async {
    await _spikeService.stopPlayback();
    await ref.read(speechOutputProvider).stop();
    if (!mounted) return;
    setState(() => _isPlayingSystem = false);
  }

  @override
  Widget build(BuildContext context) {
    assert(kDebugMode, 'DebugTtsSpikeScreen is strictly debug-only.');
    final theme = Theme.of(context);
    final latest = _history.isNotEmpty ? _history.first : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(
        title: 'Debug: Gemini TTS Spike',
        actions: [
          IconButton(
            tooltip: 'Stop audio',
            onPressed: _stopAll,
            icon: const Icon(Icons.stop_circle_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        children: [
          const StatusBanner(
            tone: StatusBannerTone.info,
            message:
                'Debug-only Spark check via FirebaseAI.googleAI(). Prompt text & audio are never logged.',
          ),
          const SizedBox(height: AppTokens.spaceMd),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Configuration',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                DropdownButtonFormField<String>(
                  initialValue: _selectedModelId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Gemini TTS Model',
                  ),
                  items: [
                    for (final m in GeminiTtsSpikeService.modelCandidates)
                      DropdownMenuItem(
                        value: m.id,
                        child: Text(m.label, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: _isGenerating
                      ? null
                      : (v) {
                          if (v != null) setState(() => _selectedModelId = v);
                        },
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedVoice,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Voice'),
                        items: [
                          for (final v in GeminiTtsSpikeService.prebuiltVoices)
                            DropdownMenuItem(
                              value: v,
                              child: Text(v, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: _isGenerating
                            ? null
                            : (v) {
                                if (v != null) {
                                  setState(() => _selectedVoice = v);
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _selectedLanguageCode,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Language Code',
                        ),
                        items: [
                          for (final lang
                              in GeminiTtsSpikeService.languageCodeOptions)
                            DropdownMenuItem<String?>(
                              value: lang,
                              child: Text(
                                lang ?? 'Auto (unset)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _isGenerating
                            ? null
                            : (v) => setState(() => _selectedLanguageCode = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Test Sentences (tap one)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                for (var i = 0;
                    i < GeminiTtsSpikeService.testSentences.length;
                    i++) ...[
                  _SentenceTile(
                    sentence: GeminiTtsSpikeService.testSentences[i],
                    selected: _selectedSentenceIndex == i,
                    onTap: () => setState(() => _selectedSentenceIndex = i),
                  ),
                  if (i < GeminiTtsSpikeService.testSentences.length - 1)
                    const SizedBox(height: AppTokens.spaceXs + 2),
                ],
                const SizedBox(height: AppTokens.spaceMd),
                PrimaryButton(
                  label: _isGenerating
                      ? 'Generating audio...'
                      : 'Generate & Play (Gemini)',
                  icon: Icons.auto_awesome_rounded,
                  isLoading: _isGenerating,
                  onPressed: _runGeminiTts,
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: _isPlayingSystem
                            ? 'System TTS Active'
                            : 'A/B System TTS',
                        icon: Icons.record_voice_over_outlined,
                        onPressed: _playSystemTts,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    OutlinedButton.icon(
                      onPressed: _stopAll,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppTokens.buttonMinHeight),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (latest != null) ...[
            const SizedBox(height: AppTokens.spaceMd),
            _LatestMetricsCard(result: latest),
          ],
          if (_history.length > 1) ...[
            const SizedBox(height: AppTokens.spaceMd),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Run Log (${_history.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  for (final item in _history.take(10))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${item.sentenceId.toUpperCase()} | ${item.modelId} | '
                        '${item.voiceName}/${item.languageCode ?? 'auto'} -> '
                        '${item.ok ? 'OK TTFA=${item.timeToFirstAudioMs}ms Total=${item.totalGenerationMs}ms Audio=${item.audioDurationMs}ms' : 'ERR:${item.errorType?.name}'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: item.ok
                              ? AppColors.primaryDark
                              : AppColors.warningText,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SentenceTile extends StatelessWidget {
  const _SentenceTile({
    required this.sentence,
    required this.selected,
    required this.onTap,
  });

  final TtsSpikeSentence sentence;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.chipRadius),
      child: Container(
        padding: const EdgeInsets.all(AppTokens.spaceSm + 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surfaceTint,
          borderRadius: BorderRadius.circular(AppTokens.chipRadius),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              sentence.label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primaryDark : AppColors.soilBrown,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sentence.text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestMetricsCard extends StatelessWidget {
  const _LatestMetricsCard({required this.result});

  final GeminiTtsSpikeResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      borderColor: result.ok ? AppColors.primary : AppColors.warningRed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Latest Call Diagnostics',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusChip(
                level: result.ok ? StatusLevel.healthy : StatusLevel.warning,
                label: result.ok
                    ? 'OK (${result.sentenceId.toUpperCase()})'
                    : (result.errorType?.name ?? 'Error'),
              ),
            ],
          ),
          if (!result.ok && result.errorSummary != null) ...[
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              tone: result.errorType ==
                      GeminiTtsSpikeErrorType.billingOrPlanRequired
                  ? StatusBannerTone.warning
                  : StatusBannerTone.caution,
              message: result.errorSummary!,
            ),
          ],
          const SizedBox(height: AppTokens.spaceSm),
          _metricRow('Model', result.modelId),
          _metricRow(
            'Voice / Lang',
            '${result.voiceName} / ${result.languageCode ?? 'Auto'}',
          ),
          _metricRow(
            'Time to first audio',
            result.timeToFirstAudioMs != null
                ? '${result.timeToFirstAudioMs} ms'
                : 'N/A',
          ),
          _metricRow('Total generation', '${result.totalGenerationMs} ms'),
          _metricRow(
            'Audio length',
            '${result.audioDurationMs} ms (${result.byteCount} B)',
          ),
          _metricRow('MIME / Playback', '${result.mimeType ?? '-'} / ${result.playbackMethod ?? '-'}'),
          _metricRow(
            'Tokens (in / out)',
            '${result.promptTokens ?? '-'} / ${result.outputTokens ?? '-'}',
          ),
          _metricRow(
            'Text parts / Finish',
            '${result.hasTextParts ? 'yes' : 'no'} / ${result.finishReasons.join(', ')}',
          ),
          _metricRow('Safety', result.safetySummary),
        ],
      ),
    );
  }

  Widget _metricRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              k,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
