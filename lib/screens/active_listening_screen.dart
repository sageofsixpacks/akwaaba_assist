import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/app_language.dart';
import '../providers/akwaaba_provider.dart';
import '../widgets/language_switcher_button.dart';
import 'confirmation_gate_screen.dart';

/// Wireframe alias for [ActiveListeningScreen].
typedef VoiceListeningScreen = ActiveListeningScreen;

/// Active Listening Screen connected to [GeminiVoiceIntentService] via
/// [AkwaabaProvider].
///
/// Displays:
/// 1. An animated microphone waveform/indicator with elapsed duration.
/// 2. The selected language badge (`Twi` / `English`) + manual language switcher.
/// 3. A **"Stop & Submit"** button that submits the recording to
///    [GeminiVoiceIntentService] (deleting the temporary WAV file in `finally`)
///    and routes to [ConfirmationGateScreen] ("Is this what you asked?").
/// 4. A **"Cancel"** button that stops recording, immediately deletes the
///    temporary audio file (AGENTS.md Rule 6), and returns to the Home Screen.
/// 5. A student prototype footer disclaimer.
class ActiveListeningScreen extends StatefulWidget {
  /// Automatically invokes `startVoiceCapture()` on mount in production.
  /// Can be set to `false` in headless widget tests without microphone hardware.
  final bool autoStartRecording;

  /// Optional fallback transcript when running on an emulator without mic input.
  final String? fallbackSimulatedTranscript;

  const ActiveListeningScreen({
    super.key,
    this.autoStartRecording = true,
    this.fallbackSimulatedTranscript,
  });

  @override
  State<ActiveListeningScreen> createState() => _ActiveListeningScreenState();
}

class _ActiveListeningScreenState extends State<ActiveListeningScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  Timer? _elapsedTimer;
  int _elapsedSeconds = 0;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_isSubmitting) {
        setState(() {
          _elapsedSeconds++;
        });
      }
    });

    if (widget.autoStartRecording) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<AkwaabaProvider>().startVoiceCapture();
      });
    }
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  String _formatElapsed(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _handleStopAndSubmit(AkwaabaProvider provider) async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
    });

    final result = await provider.stopVoiceCaptureAndAnalyze(
      simulatedTranscriptForFallback: widget.fallbackSimulatedTranscript,
    );

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ConfirmationGateScreen(
          initialTranscript: result.transcript,
          initialIntentResult: result,
          hadRedactedIds: result.hadRedactedPersonalIds,
        ),
      ),
    );
  }

  Future<void> _handleCancel(AkwaabaProvider provider) async {
    await provider.cancelVoiceCapture();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _handleSwitchToTyping(AkwaabaProvider provider) async {
    await provider.cancelVoiceCapture();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const ConfirmationGateScreen(
          initialTranscript: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AkwaabaProvider>();
    final lang = provider.currentLanguage;
    final isTwi = lang == AppLanguage.twi;
    final theme = Theme.of(context);
    final busy = _isSubmitting || provider.isTranscribing;

    return PopScope(
      canPop: !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          provider.cancelVoiceCapture();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isTwi ? 'Retie Wo Nne...' : 'Listening...',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: LanguageSwitcherButton(
                currentLanguage: lang,
                onLanguageChanged: (newLang) => provider.setLanguage(newLang),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                // 1. "Active Microphone" Badge + Selected Language Badge
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      key: const Key('listening_active_mic_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.warmGoldContainer,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.warmGoldAccent.withOpacity(0.65),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.fiber_manual_record,
                            size: 12,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Active Microphone',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: const Color(0xFF422E00),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      key: const Key('listening_language_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.deepTealContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.translate_outlined,
                            size: 15,
                            color: AppTheme.deepTealPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isTwi
                                ? 'Selected Language: Twi (Akan)'
                                : 'Selected Language: English',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppTheme.deepTealPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // 2. Animated Microphone Indicator & Waveform
                Column(
                  key: const Key('listening_waveform_indicator'),
                  children: [
                    AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, child) {
                        final pulse = busy
                            ? 1.0
                            : 1.0 + 0.08 * math.sin(_waveController.value * 2 * math.pi);
                        return Transform.scale(
                          scale: pulse,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: busy
                                  ? theme.colorScheme.secondaryContainer
                                  : theme.colorScheme.primary.withOpacity(0.14),
                              border: Border.all(
                                color: busy
                                    ? theme.colorScheme.secondary
                                    : theme.colorScheme.primary,
                                width: 3,
                              ),
                            ),
                            child: Center(
                              child: busy
                                  ? const CircularProgressIndicator()
                                  : Icon(
                                      Icons.mic,
                                      size: 52,
                                      color: theme.colorScheme.primary,
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Multi-bar Animated Audio Waveform
                    SizedBox(
                      height: 44,
                      child: AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, _) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: List<Widget>.generate(9, (index) {
                              final phase =
                                  (_waveController.value * 2 * math.pi) +
                                      (index * 0.65);
                              final height = busy
                                  ? 10.0
                                  : 10.0 + (math.sin(phase).abs() * 30.0);
                              return Container(
                                width: 6,
                                height: height,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),
                    Text(
                      busy
                          ? (isTwi
                              ? 'Yɛrehwehwɛ wo nsɛmmisa mu...'
                              : 'Analyzing your voice query...')
                          : 'Listening... Speak clearly in English or Twi',
                      key: const Key('listening_prompt_headline'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // "Voice Concierge Active" Status Bar
                    Container(
                      key: const Key('listening_concierge_status_bar'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.deepTealContainer.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.graphic_eq_rounded,
                            size: 16,
                            color: AppTheme.deepTealPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Voice Concierge Active • ${_formatElapsed(_elapsedSeconds)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppTheme.deepTealPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      key: const Key('listening_switch_to_typing_link'),
                      onPressed: busy
                          ? null
                          : () => _handleSwitchToTyping(provider),
                      icon: const Icon(Icons.keyboard_outlined, size: 18),
                      label: const Text(
                        'switch to typing',
                        style: TextStyle(
                          decoration: TextDecoration.underline,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // 3. Action Buttons: Full-width Teal "Stop & Submit" + Outlined "Cancel"
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('listening_stop_submit_button'),
                    onPressed:
                        busy ? null : () => _handleStopAndSubmit(provider),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.deepTealPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: Text(
                      isTwi ? 'Stop & Submit / Mane' : 'Stop & Submit',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('listening_cancel_button'),
                    onPressed: busy ? null : () => _handleCancel(provider),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.close),
                    label: Text(
                      isTwi ? 'Cancel / Gyae' : 'Cancel',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 4. Student Prototype Footer Disclaimer
                Container(
                  key: const Key('listening_footer_disclaimer'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withOpacity(0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isTwi
                        ? 'UPSA Adesua Nhwɛsoɔ: Akwaaba Assist kyerɛ aban akwankyerɛ a wɔahwehwɛ mu nko ara. Yɛsrɛ wo hwɛ nsɛm a ɛtwa toɔ wɔ aban dwumadibea no ankasa hɔ.'
                        : 'Student Prototype Disclaimer: Akwaaba Assist is a UPSA student prototype matching curated guidelines only. Always verify final instructions with the official institution.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
