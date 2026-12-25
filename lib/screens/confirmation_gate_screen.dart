import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/app_language.dart';
import '../providers/akwaaba_provider.dart';
import '../services/gemini_voice_intent_service.dart';
import '../widgets/language_switcher_button.dart';
import '../widgets/trust_disclaimer_card.dart';
import 'active_listening_screen.dart';
import 'service_guidance_screen.dart';

/// Wireframe alias for [ConfirmationGateScreen].
typedef VoiceConfirmationScreen = ConfirmationGateScreen;

/// Mandatory Confirmation Gate Screen ("Is this what you asked?") connected to
/// [GeminiVoiceIntentService] via [AkwaabaProvider].
///
/// Strictly enforces AGENTS.md Rule 6 & Rule 7:
/// - Displays the `transcript` returned by Gemini, the detected service badge
///   (e.g., "Passport Services"), and the detected intent goal.
/// - Provides three primary action buttons:
///   1. **"Show guidance"** (navigates to [ServiceGuidanceScreen])
///   2. **"Edit request (Type)"** (opens/focuses a pre-filled text box so the
///      user can correct any Twi transcription error and re-run intent matching)
///   3. **"Try speaking again"** (launches [ActiveListeningScreen])
/// - Displays a footer disclaimer stating this is a student prototype matching
///   curated guidelines and users must verify final instructions with the
///   official institution.
class ConfirmationGateScreen extends StatefulWidget {
  final String initialTranscript;
  final GeminiVoiceIntentResult? initialIntentResult;
  final bool hadRedactedIds;

  const ConfirmationGateScreen({
    super.key,
    required this.initialTranscript,
    this.initialIntentResult,
    this.hadRedactedIds = false,
  });

  @override
  State<ConfirmationGateScreen> createState() => _ConfirmationGateScreenState();
}

class _ConfirmationGateScreenState extends State<ConfirmationGateScreen> {
  late final TextEditingController _queryController;
  late final FocusNode _editFocusNode;

  GeminiVoiceIntentResult? _activeIntentResult;
  String? _selectedServiceOverrideId;
  GuidanceIntent? _selectedIntentOverride;
  bool _isEditingText = false;
  bool _isReanalyzing = false;

  @override
  void initState() {
    super.initState();
    _activeIntentResult = widget.initialIntentResult;
    final seedText = widget.initialTranscript.isNotEmpty
        ? widget.initialTranscript
        : (widget.initialIntentResult?.transcript ?? '');
    _queryController = TextEditingController(text: seedText);
    _editFocusNode = FocusNode();
    // Show the pre-filled editor immediately when coming from typed text or
    // empty transcript; keep collapsed behind "Edit request (Type)" when
    // arriving with a populated voice intent result.
    _isEditingText =
        widget.initialIntentResult == null || seedText.trim().isEmpty;
  }

  @override
  void dispose() {
    _queryController.dispose();
    _editFocusNode.dispose();
    super.dispose();
  }

  Future<void> _rerunIntentMatching(AkwaabaProvider provider) async {
    final editedText = _queryController.text.trim();
    setState(() {
      _isReanalyzing = true;
      _selectedServiceOverrideId = null;
      _selectedIntentOverride = null;
    });

    final updated = await provider.reanalyzeTextQuery(editedText);
    if (!mounted) return;
    setState(() {
      _activeIntentResult = updated;
      _queryController.text = updated.transcript;
      _isReanalyzing = false;
    });
  }

  void _openEditRequestBox() {
    setState(() {
      _isEditingText = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _editFocusNode.requestFocus();
      }
    });
  }

  void _trySpeakingAgain(AkwaabaProvider provider) {
    provider.clearPendingConfirmation();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const ActiveListeningScreen(),
      ),
    );
  }

  void _confirmAndProceed(AkwaabaProvider provider) {
    final editedText = _queryController.text.trim();
    final resolution = provider.resolveQuery(editedText);

    final geminiServiceId = (_activeIntentResult != null &&
            _activeIntentResult!.isSupported)
        ? _activeIntentResult!.serviceId
        : null;
    final geminiIntent = (_activeIntentResult != null &&
            _activeIntentResult!.isSupported)
        ? GuidanceIntent.fromId(_activeIntentResult!.intentCategory)
        : null;

    final targetServiceId = _selectedServiceOverrideId ??
        geminiServiceId ??
        resolution.matchedService?.id ??
        PublicServiceId.nhis.id;
    final targetIntent = _selectedIntentOverride ??
        geminiIntent ??
        resolution.matchedIntent ??
        GuidanceIntent.procedures;

    final service = provider.getServiceById(targetServiceId);
    if (service == null) return;

    provider.clearPendingConfirmation();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ServiceGuidanceScreen(
          service: service,
          initialIntent: targetIntent,
          confirmedQueryText: editedText,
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

    final liveIntentMatch = provider.classifyQuery(_queryController.text);
    final liveResolution = provider.resolveQuery(_queryController.text);

    final bool hasGeminiSupported =
        _activeIntentResult != null && _activeIntentResult!.isSupported;

    final String? detectedServiceId = _selectedServiceOverrideId ??
        (hasGeminiSupported
            ? _activeIntentResult!.serviceId
            : liveResolution.matchedService?.id);

    final effectiveService = detectedServiceId != null
        ? provider.getServiceById(detectedServiceId)
        : null;

    final effectiveIntent = _selectedIntentOverride ??
        (hasGeminiSupported
            ? (GuidanceIntent.fromId(_activeIntentResult!.intentCategory) ??
                GuidanceIntent.procedures)
            : (liveResolution.matchedIntent ?? GuidanceIntent.procedures));

    final double confidenceScore = hasGeminiSupported
        ? _activeIntentResult!.confidenceScore
        : liveIntentMatch.confidence;

    final bool isSupportedMatch =
        _selectedServiceOverrideId != null ||
        hasGeminiSupported ||
        liveIntentMatch.isSupported;

    final bool showRedactionAlert = widget.hadRedactedIds ||
        (_activeIntentResult?.hadRedactedPersonalIds ?? false) ||
        liveResolution.hadRedactedPersonalIds;

    final displayTranscript = _queryController.text.trim().isNotEmpty
        ? _queryController.text.trim()
        : (isTwi
            ? '(Nsɛmmisa biara nni ha — mia "Edit request (Type)" na twerɛ)'
            : '(No speech detected — tap "Edit request (Type)" to type your question)');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isTwi ? 'Nsɛmmisa Nhwehwɛmu' : 'Confirm Your Question',
          style: const TextStyle(fontWeight: FontWeight.w700),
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. Headline Card: "Is this what you asked?" + Gemini Transcript
            Card(
              key: const Key('confirmation_gate_header_card'),
              elevation: 0,
              color: theme.colorScheme.primaryContainer.withOpacity(0.55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.fact_check_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isTwi
                                ? 'Is this what you asked? / Wei ne deɛ wobisaaɛ?'
                                : 'Is this what you asked?',
                            key: const Key('confirmation_gate_title'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isTwi ? 'Deɛ Wokaaɛ (Transcript):' : 'Captured Transcript:',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '"$displayTranscript"',
                            key: const Key('confirmation_transcript_display'),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Detected Service Badge & Detected Intent Goal Badge
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          key: const Key('confirmation_detected_service_badge'),
                          avatar: Icon(
                            isSupportedMatch
                                ? Icons.account_balance_outlined
                                : Icons.help_outline,
                            size: 16,
                          ),
                          label: Text(
                            isSupportedMatch && effectiveService != null
                                ? effectiveService.localizedName(lang)
                                : (isTwi
                                    ? 'Dwumadibea: Unknown (Nka 6 No Ho)'
                                    : 'Service: Unknown (Outside 6 Services)'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Chip(
                          key: const Key('confirmation_detected_intent_badge'),
                          avatar: const Icon(Icons.flag_outlined, size: 16),
                          label: Text(
                            isSupportedMatch
                                ? (isTwi
                                    ? 'Detected Goal: ${effectiveIntent.localizedLabel(lang)}'
                                    : 'Detected Goal: ${effectiveIntent.localizedLabel(lang)}')
                                : (isTwi ? 'Detected Goal: Unknown' : 'Detected Goal: Unknown'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (isSupportedMatch && confidenceScore > 0)
                          Chip(
                            key: const Key('confirmation_confidence_badge'),
                            label: Text(
                              '${(confidenceScore * 100).round()}% match',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Mini Playback Bar for Recorded Clip / Transcript Audio Preview
                    Container(
                      key: const Key('confirmation_clip_playback_bar'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.creamCardSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.subtleBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.play_circle_filled_rounded,
                            color: AppTheme.deepTealPrimary,
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isTwi
                                      ? 'Recorded Clip • Yɛapopa WAV no dada (Rule 6)'
                                      : 'Recorded Clip • Temp WAV deleted after ASR',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.highContrastInk,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: 1.0,
                                    minHeight: 4,
                                    backgroundColor: AppTheme.subtleBorder,
                                    color: AppTheme.deepTealPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '00:04',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              color: AppTheme.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (showRedactionAlert) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('privacy_redaction_alert'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.privacy_tip_outlined,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isTwi
                            ? 'Bammɔ Kɔkɔbɔ: Yɛapopa Ghana Card PIN, Passport nɔma, anaa ID nɔma a na ɛwɔ wo nsɛmmisa mu no. Akwaaba Assist nnye ankorankorɛ ID nɔma.'
                            : 'Privacy Guard: A personal ID (Ghana Card PIN, Passport number, or ID number) was automatically redacted. Akwaaba Assist never collects personal IDs.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (!isSupportedMatch) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('unsupported_query_fallback_banner'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.warmGoldContainer.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.warmGoldAccent.withOpacity(0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFF422E00),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Akwaaba Assist only covers NHIS, Ghana Card, Passport, DVLA, ECG, and SSNIT.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFF422E00),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Twi: Akwaaba Assist boa NHIS, Ghana Card, Passport, DVLA, ECG, ne SSNIT dwumadie 6 yi nko ara. Paw baako wɔ aseɛ ha:',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFF422E00),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.services
                          .map(
                            (svc) => ActionChip(
                              key: Key('fallback_quick_service_${svc.id}'),
                              avatar: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: AppTheme.deepTealPrimary,
                              ),
                              label: Text(
                                svc.code == 'MFA'
                                    ? 'Passport'
                                    : (svc.code == 'NIA'
                                        ? 'Ghana Card'
                                        : svc.code),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              onPressed: () {
                                provider.clearPendingConfirmation();
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => ServiceGuidanceScreen(
                                      service: svc,
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // 2. Three Stacked Action Buttons:
            //    - "Show guidance →" (primary teal)
            //    - "Edit request (Type)"
            //    - "Try speaking again"
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('confirmation_proceed_button'),
                onPressed: _isReanalyzing
                    ? null
                    : () => _confirmAndProceed(provider),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.deepTealPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                icon: const Icon(Icons.check_circle_outline),
                label: Text(
                  isTwi
                      ? 'Show guidance → / Kyerɛ Akwankyerɛ'
                      : 'Show guidance →',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const Key('confirmation_edit_request_button'),
                onPressed: _openEditRequestBox,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text(
                  'Edit request (Type)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('confirmation_try_speaking_again_button'),
                onPressed: () => _trySpeakingAgain(provider),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.mic_none_outlined, size: 18),
                label: const Text(
                  'Try speaking again',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            // 3. Pre-filled Text-Edit Fallback & Re-run Intent Matching Panel
            if (_isEditingText) ...[
              const SizedBox(height: 18),
              Card(
                key: const Key('confirmation_edit_panel'),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isTwi
                            ? 'Sesa anaa Twerɛ Wo Nsɛmmisa (Correct Twi / English Text):'
                            : 'Edit Request & Re-run Intent Matching:',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('confirmation_gate_text_field'),
                        controller: _queryController,
                        focusNode: _editFocusNode,
                        maxLines: 3,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: isTwi
                              ? 'Nhwɛsoɔ: Sika sɛn na wɔtua ma Ghana Passport foforɔ?'
                              : 'e.g., How much is a Ghana passport renewal and what documents do I need?',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: isTwi ? 'Popa' : 'Clear text',
                            onPressed: () {
                              _queryController.clear();
                              setState(() {});
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('confirmation_rerun_match_button'),
                          onPressed: _isReanalyzing
                              ? null
                              : () => _rerunIntentMatching(provider),
                          icon: _isReanalyzing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome_outlined, size: 18),
                          label: Text(
                            _isReanalyzing
                                ? (isTwi
                                    ? 'Rehwehwɛ Mu...'
                                    : 'Re-running Intent Match...')
                                : (isTwi
                                    ? 'San Hwehwɛ Botaeɛ (Re-run Intent Match)'
                                    : 'Re-run Intent Matching'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Manual Bounded Scope Override Dropdowns (6 Services x 4 Intents)
            DropdownButtonFormField<String>(
              key: const Key('confirmation_service_dropdown'),
              isExpanded: true,
              value: effectiveService?.id ?? PublicServiceId.nhis.id,
              decoration: InputDecoration(
                labelText:
                    isTwi ? 'Aban Dwumadibea (Service)' : 'Public Service (6 Supported)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: provider.services
                  .map(
                    (s) => DropdownMenuItem<String>(
                      value: s.id,
                      child: Text(
                        '${s.code} — ${s.localizedName(lang)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedServiceOverrideId = val;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<GuidanceIntent>(
              key: const Key('confirmation_intent_dropdown'),
              isExpanded: true,
              value: effectiveIntent,
              decoration: InputDecoration(
                labelText: isTwi ? 'Nsɛm Botaeɛ (Intent)' : 'Guidance Intent Goal',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: GuidanceIntent.values
                  .map(
                    (intent) => DropdownMenuItem<GuidanceIntent>(
                      value: intent,
                      child: Text(
                        intent.localizedLabel(lang),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedIntentOverride = val;
                });
              },
            ),

            const SizedBox(height: 20),

            // 4. Footer Disclaimer (Student Prototype matching curated guidelines + official verification)
            Container(
              key: const Key('confirmation_footer_disclaimer'),
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withOpacity(0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isTwi
                    ? 'UPSA Adesua Nhwɛsoɔ Kɔkɔbɔ: Akwaaba Assist yɛ adesua nhwɛsoɔ a ɛde aban akwankyerɛ a wɔahwehwɛ mu ma nko ara. Yɛsrɛ wo hwɛ nsɛm a ɛtwa toɔ wɔ aban dwumadibea no ankasa hɔ.'
                    : 'Student Prototype Disclaimer: Akwaaba Assist is a student prototype matching curated guidelines only. Users must verify final instructions with the official institution.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            TrustDisclaimerCard(
              officialSourceUrl: effectiveService?.officialSourceUrl ??
                  'https://www.ghana.gov.gh',
              lastVerifiedDate:
                  effectiveService?.lastVerifiedDate ?? '2026-10-15',
              disclaimerText: provider.disclaimer,
              languageCode: lang,
            ),
          ],
        ),
      ),
    );
  }
}
