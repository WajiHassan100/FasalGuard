import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import 'agent_session_provider.dart';

/// Debug-only console (`kDebugMode`) to exercise the Gemini tool-calling agent
/// on device before M8/M9 end-user UIs are added.
class DebugAgentConsoleScreen extends ConsumerStatefulWidget {
  const DebugAgentConsoleScreen({super.key});

  static const List<String> samplePrompts = <String>[
    'Check 7-day spray weather for my crops in my city',
    'Check cotton mandi price and advise whether to sell at Rs. 8,500',
    'Check wheat_leaf_rust treatment, schedule a safe spray, and add recommended medicine to cart',
  ];

  static const List<String> samplePromptsUr = <String>[
    'میرے شہر میں میری فصلوں کے لیے 7 دن کا موسم اور سپرے کا وقت چیک کریں',
    'کپاس کا منڈی ریٹ بتائیں اور 8500 روپے پر بیچنے کا مشورہ دیں',
    'گندم کے پتوں کے زنگ کا علاج دیکھیں، محفوظ سپرے شیڈیول کریں اور دوا کارٹ میں ڈالیں',
  ];

  static const List<String> samplePromptsRomanUr = <String>[
    'Mere shehar mein meri faslon ke liye 7 din ka mausam aur spray waqt check karein',
    'Kapas ka mandi rate batayein aur Rs. 8,500 par bechne ka mashwara dein',
    'Gandum ke wheat_leaf_rust ka ilaj dekhein, mehfooz spray schedule karein aur dawa cart mein daalein',
  ];

  static List<String> promptsFor(AppLanguage language) => switch (language) {
        AppLanguage.english => samplePrompts,
        AppLanguage.urdu => samplePromptsUr,
        AppLanguage.romanUrdu => samplePromptsRomanUr,
      };

  static const List<String> sampleChipLabels = <String>[
    'Weather + Spray Check',
    'Mandi + Sell Advice (Rs. 8,500)',
    'Multi-step: Treatment + Spray + Cart',
  ];

  static List<String> chipLabelsFor(AppLanguage language) => switch (language) {
        AppLanguage.english => sampleChipLabels,
        AppLanguage.urdu => const <String>[
          'موسم + سپرے چیک',
          'منڈی + مشورہ (8,500)',
          'مکمل کارروائی: علاج + سپرے + کارٹ',
        ],
        AppLanguage.romanUrdu => const <String>[
          'Mausam + Spray Check',
          'Mandi + Mashwara (Rs. 8,500)',
          'Ilaj + Spray + Cart',
        ],
      };

  @override
  ConsumerState<DebugAgentConsoleScreen> createState() =>
      _DebugAgentConsoleScreenState();
}

class _DebugAgentConsoleScreenState
    extends ConsumerState<DebugAgentConsoleScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _showRawToolDetails = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendPrompt([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty) return;
    if (preset == null) {
      _inputController.clear();
    }
    _scrollToBottomSoon();
    await ref.read(agentSessionProvider.notifier).send(text);
    _scrollToBottomSoon();
  }

  void _scrollToBottomSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      unawaited(
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppTokens.transitionFast,
          curve: Curves.easeOut,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    assert(kDebugMode, 'DebugAgentConsoleScreen is strictly for debug builds.');

    ref.listen<AgentSessionState>(agentSessionProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length ||
          prev?.activeSteps.length != next.activeSteps.length ||
          prev?.error != next.error ||
          prev?.isRunning != next.isRunning) {
        _scrollToBottomSoon();
      }
    });

    final session = ref.watch(agentSessionProvider);
    final activeLang = ref.watch(localeControllerProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(
        title: 'Debug Agent Console',
        actions: [
          if (kDebugMode)
            IconButton(
              key: const ValueKey('agent_console_open_tts_spike_btn'),
              tooltip: 'Gemini TTS Spike',
              onPressed: () => context.push(AppRoutes.debugTts),
              icon: const Icon(Icons.record_voice_over_outlined),
            ),
          IconButton(
            key: const ValueKey('agent_console_clear_btn'),
            tooltip: 'Clear session',
            onPressed: session.messages.isEmpty && !session.isRunning
                ? null
                : () => ref.read(agentSessionProvider.notifier).clear(),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _ConsoleToolbar(
              activeLang: activeLang,
              showRawToolDetails: _showRawToolDetails,
              onLanguageChanged: (lang) =>
                  ref.read(localeControllerProvider.notifier).setLanguage(lang),
              onRawToggleChanged: (val) =>
                  setState(() => _showRawToolDetails = val),
              isRunning: session.isRunning,
              onSampleTap: (index) => _sendPrompt(
                DebugAgentConsoleScreen.promptsFor(activeLang)[index],
              ),
            ),
            Expanded(
              child: session.messages.isEmpty &&
                      !session.isRunning &&
                      session.error == null
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppTokens.spaceMd),
                        child: EmptyStateCard(
                          icon: Icons.smart_toy_outlined,
                          title: 'FasalGuard Agent Console (Debug)',
                          subtitle:
                              'Tap any sample prompt above or type a farming question in English, اردو, or Roman Urdu to watch real tool calls execute.',
                        ),
                      ),
                    )
                  : ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(AppTokens.spaceMd),
                      children: [
                        for (final entry in session.messages) ...[
                          _MessageBlock(
                            entry: entry,
                            showRawToolDetails: _showRawToolDetails,
                          ),
                          const SizedBox(height: AppTokens.spaceMd),
                        ],
                        if (session.isRunning) ...[
                          if (session.activeSteps.isNotEmpty)
                            AgentActivityTimeline(
                              steps: session.activeSteps,
                              showDebugDetails: _showRawToolDetails,
                            )
                          else
                            AppCard(
                              child: Row(
                                children: [
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppTokens.spaceSm + 4),
                                  Expanded(
                                    child: Text(
                                      'Thinking and selecting tools...',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: AppTokens.spaceMd),
                        ],
                        if (session.error != null) ...[
                          if (session.activeSteps.isNotEmpty &&
                              !session.isRunning) ...[
                            AgentActivityTimeline(
                              steps: session.activeSteps,
                              showDebugDetails: _showRawToolDetails,
                            ),
                            const SizedBox(height: AppTokens.spaceSm),
                          ],
                          StatusBanner(
                            key: const ValueKey('agent_console_error_banner'),
                            tone: StatusBannerTone.warning,
                            message: AgentActivityTimeline.localizeError(
                              l10n,
                              session.error!,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceMd),
                        ],
                      ],
                    ),
            ),
            _ComposerBar(
              controller: _inputController,
              isRunning: session.isRunning,
              onSend: _sendPrompt,
              onCancel: () => ref.read(agentSessionProvider.notifier).cancel(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsoleToolbar extends StatelessWidget {
  const _ConsoleToolbar({
    required this.activeLang,
    required this.showRawToolDetails,
    required this.onLanguageChanged,
    required this.onRawToggleChanged,
    required this.isRunning,
    required this.onSampleTap,
  });

  final AppLanguage activeLang;
  final bool showRawToolDetails;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final ValueChanged<bool> onRawToggleChanged;
  final bool isRunning;
  final ValueChanged<int> onSampleTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        AppTokens.spaceSm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                key: const ValueKey('agent_console_locale_en'),
                label: const Text('EN'),
                selected: activeLang == AppLanguage.english,
                onSelected: (_) => onLanguageChanged(AppLanguage.english),
              ),
              ChoiceChip(
                key: const ValueKey('agent_console_locale_ur'),
                label: const Text('اردو'),
                selected: activeLang == AppLanguage.urdu,
                onSelected: (_) => onLanguageChanged(AppLanguage.urdu),
              ),
              ChoiceChip(
                key: const ValueKey('agent_console_locale_ur_Latn'),
                label: const Text('Roman Urdu'),
                selected: activeLang == AppLanguage.romanUrdu,
                onSelected: (_) => onLanguageChanged(AppLanguage.romanUrdu),
              ),
              FilterChip(
                key: const ValueKey('agent_console_raw_toggle'),
                label: Text(
                  'Raw tool logs',
                  style: theme.textTheme.labelMedium,
                ),
                selected: showRawToolDetails,
                onSelected: onRawToggleChanged,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0;
                    i <
                        DebugAgentConsoleScreen.chipLabelsFor(activeLang)
                            .length;
                    i++) ...[
                  ActionChip(
                    key: ValueKey('agent_sample_chip_$i'),
                    avatar: const Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      DebugAgentConsoleScreen.chipLabelsFor(activeLang)[i],
                    ),
                    onPressed: isRunning ? null : () => onSampleTap(i),
                  ),
                  if (i <
                      DebugAgentConsoleScreen.chipLabelsFor(activeLang).length -
                          1)
                    const SizedBox(width: AppTokens.spaceSm),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBlock extends StatelessWidget {
  const _MessageBlock({
    required this.entry,
    required this.showRawToolDetails,
  });

  final AgentChatEntry entry;
  final bool showRawToolDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (entry.isUser) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Container(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppTokens.cardRadius),
            ),
            child: Text(
              entry.text,
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entry.steps.isNotEmpty) ...[
          AgentActivityTimeline(
            steps: entry.steps,
            showDebugDetails: showRawToolDetails,
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],
        if (entry.unverifiedFigures) ...[
          StatusBanner(
            key: const ValueKey('agent_unverified_figures_banner'),
            tone: StatusBannerTone.caution,
            message: l10n.agentUnverifiedFiguresWarning,
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],
        if (entry.reachedStepLimit) ...[
          StatusBanner(
            key: const ValueKey('agent_step_limit_banner'),
            tone: StatusBannerTone.info,
            message: l10n.agentStepLimitWarning,
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],
        AppCard(
          child: SelectableText(
            entry.text,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.isRunning,
    required this.onSend,
    required this.onCancel,
  });

  final TextEditingController controller;
  final bool isRunning;
  final VoidCallback onSend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        AppTokens.spaceMd,
      ),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('agent_console_input'),
              controller: controller,
              enabled: !isRunning,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Ask FasalGuard agent...',
                prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          if (isRunning)
            SizedBox(
              height: AppTokens.buttonMinHeight,
              child: OutlinedButton.icon(
                key: const ValueKey('agent_console_cancel_btn'),
                onPressed: onCancel,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Cancel'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warningText,
                  side: const BorderSide(color: AppColors.warningRed),
                ),
              ),
            )
          else
            SizedBox(
              height: AppTokens.buttonMinHeight,
              child: FilledButton.icon(
                key: const ValueKey('agent_console_send_btn'),
                onPressed: onSend,
                icon: const Icon(Icons.send_rounded),
                label: const Text('Send'),
              ),
            ),
        ],
      ),
    );
  }
}
