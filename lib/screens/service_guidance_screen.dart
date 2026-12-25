import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../features/feedback/anonymous_feedback_sheet.dart';
import '../models/app_language.dart';
import '../models/curated_guidance_document.dart';
import '../models/guidance_entry.dart';
import '../models/public_service_model.dart';
import '../providers/akwaaba_provider.dart';
import '../widgets/language_switcher_button.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/trust_disclaimer_card.dart';

/// Wireframe alias for [ServiceGuidanceScreen].
typedef GuidanceDetailScreen = ServiceGuidanceScreen;

/// Guidance Detail Screen (`GuidanceDetailScreen`) displaying curated bilingual
/// public service guidance across the 4 bounded intents (`procedures`,
/// `documents`, `fees`, `centres`).
///
/// Features:
/// - Top **Voice Narration** card defaulting to bundled offline Twi audio
///   (`assets/audio/twi/{service}_{intent}_twi.mp3`) with quick toggle to
///   listen/read in English (`flutter_tts`).
/// - Numbered step-by-step cards + tappable sections for **Required documents**,
///   **Fees & steps**, and **Service centres**.
/// - Highlighted **Official Processing Fees** warning box noting Akwaaba Assist
///   does not process payments, plus a **"Visit Official Fee Schedule"** external
///   link button.
/// - Footer displaying the official `Source` URL and `Last reviewed` date, plus
///   [OfflineStatusBanner] when disconnected.
class ServiceGuidanceScreen extends StatefulWidget {
  final PublicServiceModel service;
  final GuidanceIntent initialIntent;
  final String? confirmedQueryText;

  const ServiceGuidanceScreen({
    super.key,
    required this.service,
    this.initialIntent = GuidanceIntent.procedures,
    this.confirmedQueryText,
  });

  @override
  State<ServiceGuidanceScreen> createState() => _ServiceGuidanceScreenState();
}

class _ServiceGuidanceScreenState extends State<ServiceGuidanceScreen> {
  late GuidanceIntent _selectedIntent;

  @override
  void initState() {
    super.initState();
    _selectedIntent = widget.initialIntent;
  }

  IconData _intentIcon(GuidanceIntent intent) {
    return switch (intent) {
      GuidanceIntent.procedures => Icons.format_list_numbered_outlined,
      GuidanceIntent.documents => Icons.folder_shared_outlined,
      GuidanceIntent.fees => Icons.payments_outlined,
      GuidanceIntent.centres => Icons.location_on_outlined,
    };
  }

  Future<void> _launchOfficialUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AkwaabaProvider>();
    final lang = provider.currentLanguage;
    final isTwi = lang == AppLanguage.twi;
    final theme = Theme.of(context);

    final GuidanceEntry? entry = provider.getGuidance(
      serviceId: widget.service.id,
      intent: _selectedIntent,
    );
    final CuratedGuidanceDocument? curatedDoc = provider.getCuratedDocument(
      serviceId: widget.service.id,
      intentCategory: _selectedIntent.id,
    );

    final steps = entry?.localizedStepsList(lang) ??
        curatedDoc?.localizedSteps(lang) ??
        const <String>[];
    final officialSourceUrl = curatedDoc?.officialSourceUrl ??
        entry?.officialSourceUrl ??
        widget.service.officialSourceUrl;
    final lastVerifiedDate = curatedDoc?.lastVerifiedDate ??
        entry?.lastVerifiedDate ??
        widget.service.lastVerifiedDate;
    final audioTwiAsset = curatedDoc?.audioTwiAsset ??
        'assets/audio/twi/${widget.service.id}_${_selectedIntent.id}_twi.mp3';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.service.code,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            key: const Key('guidance_bookmark_button'),
            tooltip: provider.isServiceSaved(widget.service.id)
                ? (isTwi ? 'Yi firi Saved mu' : 'Remove from Saved')
                : (isTwi ? 'Kora ma Offline' : 'Save for Offline'),
            onPressed: () => provider.toggleSavedService(widget.service.id),
            icon: Icon(
              provider.isServiceSaved(widget.service.id)
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
            ),
          ),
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
            // Offline Status Banner (visible whenever disconnected)
            OfflineStatusBanner(
              isOnline: provider.isOnline,
              languageCode: lang,
            ),

            // 1. Top "Voice Narration" Card defaulting to Twi Audio + English Quick Toggle
            Card(
              key: const Key('guidance_voice_narration_card'),
              elevation: 0,
              color: AppTheme.deepTealContainer.withOpacity(0.55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: AppTheme.deepTealPrimary.withOpacity(0.25),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.headphones_rounded,
                          color: AppTheme.deepTealPrimary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Voice Narration',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppTheme.deepTealPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        if (curatedDoc != null &&
                            curatedDoc.indicativeFees.isVerified)
                          Container(
                            key: const Key('guidance_verified_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.deepTealPrimary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isTwi ? 'Wɔahwehwɛ Mu' : 'Verified',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.service.localizedName(lang),
                      key: const Key('guidance_service_name'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.service.localizedAgency(lang),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (entry != null) ...[
                      // Prominent Default Twi Audio Playback Button (Offline)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('play_twi_audio_button'),
                          onPressed: () => provider.speakGuidance(
                            entry,
                            overrideLanguageCode: AppLanguage.twi,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.deepTealPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: Icon(
                            provider.isSpeaking
                                ? Icons.stop_circle_outlined
                                : Icons.volume_up_rounded,
                          ),
                          label: Text(
                            provider.isSpeaking
                                ? (isTwi
                                    ? 'Gyae Twi Audio (Stop)'
                                    : 'Stop Twi Audio')
                                : 'Play Twi Audio (Offline)',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Quick Toggle to Listen / Read in English (flutter_tts)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('guidance_quick_language_toggle'),
                              onPressed: () => provider.toggleLanguage(),
                              icon: const Icon(Icons.translate_outlined, size: 18),
                              label: Text(
                                isTwi ? 'Read in English' : 'Read in Twi',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              key: const Key('khaya_tts_speak_button'),
                              onPressed: () => provider.speakGuidance(
                                entry,
                                overrideLanguageCode: AppLanguage.english,
                              ),
                              icon: const Icon(
                                Icons.record_voice_over_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'English TTS',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Offline Twi Audio Asset: $audioTwiAsset',
                        key: const Key('guidance_twi_asset_label'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppTheme.mutedInk,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],

                    if (widget.service.ussdCode != null) ...[
                      const SizedBox(height: 10),
                      Chip(
                        avatar: const Icon(Icons.dialpad, size: 16),
                        label: Text(
                          isTwi
                              ? 'Aban USSD Nɔma: ${widget.service.ussdCode}'
                              : 'Official USSD Shortcode: ${widget.service.ussdCode}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],

                    if (widget.confirmedQueryText != null &&
                        widget.confirmedQueryText!.isNotEmpty) ...[
                      const Divider(height: 20),
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_outlined,
                            size: 18,
                            color: AppTheme.deepTealPrimary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isTwi
                                  ? 'Nsɛmmisa a Woasi So Dua: "${widget.confirmedQueryText}"'
                                  : 'Confirmed Query: "${widget.confirmedQueryText}"',
                              key: const Key('confirmed_query_banner_text'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 4 Bounded Intent Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: GuidanceIntent.values.map((intent) {
                  final isSelected = intent == _selectedIntent;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('intent_chip_${intent.id}'),
                      avatar: Icon(_intentIcon(intent), size: 18),
                      label: Text(intent.localizedLabel(lang)),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedIntent = intent;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // 2. Active Section Summary & Numbered Step-by-Step Cards
            if (entry != null) ...[
              Text(
                entry.localizedTitle(lang),
                key: const Key('guidance_entry_title'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warmGoldContainer.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  entry.localizedSummary(lang),
                  key: const Key('guidance_entry_summary'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Numbered Step-by-Step Cards
              ...List<Widget>.generate(steps.length, (index) {
                return Card(
                  key: Key('guidance_step_card_${index + 1}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppTheme.deepTealPrimary,
                          foregroundColor: Colors.white,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            steps[index],
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 12),

            // 3. Tappable Curated Sections: Required documents, Fees & steps, Service centres
            _TappableGuidanceSectionTile(
              key: const Key('guidance_section_documents'),
              icon: Icons.folder_shared_outlined,
              title: isTwi ? 'Required documents / Nkrataa' : 'Required documents',
              subtitle: isTwi
                  ? 'Hwɛ nkrataa a ɛho hia nyinaa'
                  : 'Checklist of required IDs and supporting proofs',
              isSelected: _selectedIntent == GuidanceIntent.documents,
              onTap: () =>
                  setState(() => _selectedIntent = GuidanceIntent.documents),
            ),
            const SizedBox(height: 8),
            _TappableGuidanceSectionTile(
              key: const Key('guidance_section_fees'),
              icon: Icons.payments_outlined,
              title: isTwi ? 'Fees & steps / Sika ne Ɔkwan' : 'Fees & steps',
              subtitle: isTwi
                  ? 'Hwɛ aban sika nhyehyɛeɛ ne akwankyerɛ'
                  : 'Statutory fee structure, exemptions & cashless rules',
              isSelected: _selectedIntent == GuidanceIntent.fees,
              onTap: () =>
                  setState(() => _selectedIntent = GuidanceIntent.fees),
            ),
            const SizedBox(height: 8),
            _TappableGuidanceSectionTile(
              key: const Key('guidance_section_centres'),
              icon: Icons.location_on_outlined,
              title: isTwi ? 'Service centres / Adwumayɛbea' : 'Service centres',
              subtitle: isTwi
                  ? 'Hwɛ adwumayɛbea mmeaeɛ ne nnɔnhwerew'
                  : 'Head office, regional/district branches & helplines',
              isSelected: _selectedIntent == GuidanceIntent.centres,
              onTap: () =>
                  setState(() => _selectedIntent = GuidanceIntent.centres),
            ),

            const SizedBox(height: 16),

            // 4. Highlighted "Official Processing Fees" Warning Box + "Visit Official Fee Schedule" Button
            Container(
              key: const Key('official_processing_fees_warning_box'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.warmGoldContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.warmGoldAccent, width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFF422E00),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Official Processing Fees',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: const Color(0xFF422E00),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isTwi
                        ? 'Akwaaba Assist nnye sika biara. Aban sika nhyehyɛeɛ tumi sesa, enti hwɛ sika pɛpɛɛpɛ no wɔ aban wɛbsaet no so anaa adwumayɛbea hɔ.'
                        : 'Akwaaba Assist does not process payments. All statutory fees are indicative and subject to periodic updates — always confirm current rates on the official institutional portal.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF422E00),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('visit_official_fee_schedule_button'),
                      onPressed: () => _launchOfficialUrl(officialSourceUrl),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text(
                        'Visit Official Fee Schedule',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (provider.lastStatusBanner != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  provider.lastStatusBanner!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Optional Anonymous Feedback Button (1–5 clarity rating; zero PII)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('guidance_open_feedback_button'),
                onPressed: () => showAnonymousFeedbackDialog(
                  context,
                  serviceId: widget.service.id,
                ),
                icon: const Icon(Icons.rate_review_outlined, size: 18),
                label: Text(
                  isTwi
                      ? 'Ma Yɛn Nsusuiɛ (Rate Clarity 1–5)'
                      : 'Give Anonymous Feedback (1–5)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 5. Footer displaying Official Source URL & Last Reviewed Date + Disclaimer
            Container(
              key: const Key('guidance_source_last_reviewed_footer'),
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.creamCardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.subtleBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Source: $officialSourceUrl',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppTheme.deepTealPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Last reviewed: $lastVerifiedDate',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.mutedInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            TrustDisclaimerCard(
              officialSourceUrl: officialSourceUrl,
              lastVerifiedDate: lastVerifiedDate,
              disclaimerText: provider.disclaimer,
              languageCode: lang,
            ),
          ],
        ),
      ),
    );
  }
}

class _TappableGuidanceSectionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _TappableGuidanceSectionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.deepTealContainer.withOpacity(0.55)
              : AppTheme.creamCardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppTheme.deepTealPrimary : AppTheme.subtleBorder,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.deepTealPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.mutedInk),
          ],
        ),
      ),
    );
  }
}
