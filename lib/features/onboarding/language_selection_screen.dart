import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/app_language.dart';
import '../../providers/akwaaba_provider.dart';
import '../../providers/language_provider.dart';
import '../../screens/home_screen.dart';

/// Onboarding Step 2: Language Preference Screen (`LanguageSelectionScreen`).
///
/// Wireframe elements:
/// - Header: "Choose your language / Po w'akasa"
/// - Selectable cards for **Twi** ("Kasa kyerɛ me wɔ Twi mu" — Ready) and
///   **English** (Ready), each with a speaker preview icon.
/// - Disabled "UPCOMING LANGUAGES" section showing **Ga**, **Ewe**, and
///   **Hausa** labeled "Coming later" (AGENTS.md Rule 4 schema readiness).
/// - Footer note ("You can change your language anytime in Settings without
///   losing anything") and a "Continue →" button leading to [HomeScreen].
class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  static const String onboardingCompletePrefsKey = 'akwaaba_onboarding_complete';

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  /// Primary showcase language defaults to Twi (`twi`).
  String _selectedLang = AppLanguage.twi;
  String? _previewFeedback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final langProvider = context.read<LanguageProvider?>();
      if (langProvider != null) {
        setState(() {
          _selectedLang = langProvider.currentLanguage;
        });
      }
    });
  }

  void _triggerSpeakerPreview(String langCode) {
    final provider = context.read<AkwaabaProvider?>();
    if (langCode == AppLanguage.twi) {
      provider?.audioService.speakTwiWithAdwoaLeeCadence(
        'Akwaaba! Mepa wo kyɛw, kasa kyerɛ me wɔ Twi mu.',
      );
    } else {
      provider?.audioService.speakEnglishOnDevice(
        'Welcome to Akwaaba Assist! Ask your question in plain English.',
      );
    }
    setState(() {
      _previewFeedback = langCode == AppLanguage.twi
          ? 'Twi Preview: "Akwaaba! Kasa kyerɛ me wɔ Twi mu."'
          : 'English Preview: "Welcome to Akwaaba Assist! Ask in English."';
    });
  }

  Future<void> _handleContinue() async {
    final akwaabaProvider = context.read<AkwaabaProvider?>();
    final languageProvider = context.read<LanguageProvider?>();

    await languageProvider?.setLanguage(_selectedLang);
    await akwaabaProvider?.setLanguage(_selectedLang);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        LanguageSelectionScreen.onboardingCompletePrefsKey,
        true,
      );
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Akwaaba Assist',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            // Header: "Choose your language / Po w'akasa"
            Text(
              "Choose your language / Po w'akasa",
              key: const Key('language_selection_header'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: AppTheme.highContrastInk,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Select your preferred voice and reading language. Tap the speaker icon to preview.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.mutedInk,
              ),
            ),

            const SizedBox(height: 18),

            // Selectable Card 1: Twi (Primary Showcase Language — Ready)
            _SelectableLanguageCard(
              key: const Key('language_card_twi'),
              title: 'Twi',
              subtitle: 'Kasa kyerɛ me wɔ Twi mu',
              statusLabel: 'Ready',
              isSelected: _selectedLang == AppLanguage.twi,
              previewButtonKey: const Key('language_preview_twi_button'),
              onTap: () => setState(() => _selectedLang = AppLanguage.twi),
              onPreviewTap: () => _triggerSpeakerPreview(AppLanguage.twi),
            ),

            const SizedBox(height: 12),

            // Selectable Card 2: English (Ready)
            _SelectableLanguageCard(
              key: const Key('language_card_en'),
              title: 'English',
              subtitle: 'Speak & read public guidance in English',
              statusLabel: 'Ready',
              isSelected: _selectedLang == AppLanguage.english,
              previewButtonKey: const Key('language_preview_en_button'),
              onTap: () => setState(() => _selectedLang = AppLanguage.english),
              onPreviewTap: () => _triggerSpeakerPreview(AppLanguage.english),
            ),

            if (_previewFeedback != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('language_preview_banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.deepTealContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.volume_up_rounded,
                      color: AppTheme.deepTealPrimary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _previewFeedback!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.highContrastInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Disabled "UPCOMING LANGUAGES" section: Ga, Ewe, Hausa ("Coming later")
            Text(
              'UPCOMING LANGUAGES',
              key: const Key('upcoming_languages_section'),
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppTheme.mutedInk,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 10),
            const _UpcomingLanguageTile(
              key: Key('upcoming_language_ga'),
              name: 'Ga',
              nativeLabel: 'Gã (gaa)',
            ),
            const SizedBox(height: 8),
            const _UpcomingLanguageTile(
              key: Key('upcoming_language_ewe'),
              name: 'Ewe',
              nativeLabel: 'Eʋegbe (ewe)',
            ),
            const SizedBox(height: 8),
            const _UpcomingLanguageTile(
              key: Key('upcoming_language_hausa'),
              name: 'Hausa',
              nativeLabel: 'Hausa (hau)',
            ),

            const SizedBox(height: 24),

            // Footer note
            Text(
              'You can change your language anytime in Settings without losing anything',
              key: const Key('language_selection_footer_note'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.mutedInk,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 14),

            // Full-width "Continue →" button leading to HomeScreen
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('language_continue_button'),
                onPressed: _handleContinue,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.deepTealPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Continue →',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableLanguageCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String statusLabel;
  final bool isSelected;
  final Key previewButtonKey;
  final VoidCallback onTap;
  final VoidCallback onPreviewTap;

  const _SelectableLanguageCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.isSelected,
    required this.previewButtonKey,
    required this.onTap,
    required this.onPreviewTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.deepTealContainer.withOpacity(0.55)
              : AppTheme.creamCardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.deepTealPrimary : AppTheme.subtleBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: isSelected ? AppTheme.deepTealPrimary : AppTheme.mutedInk,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.deepTealPrimary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          statusLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: previewButtonKey,
              tooltip: 'Preview $title voice',
              onPressed: onPreviewTap,
              icon: const Icon(
                Icons.volume_up_rounded,
                color: AppTheme.deepTealPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingLanguageTile extends StatelessWidget {
  final String name;
  final String nativeLabel;

  const _UpcomingLanguageTile({
    super.key,
    required this.name,
    required this.nativeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: 0.62,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.creamCardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.subtleBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_clock_outlined, size: 18, color: AppTheme.mutedInk),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$name  •  $nativeLabel',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.mutedInk,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.warmGoldContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Coming later',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF422E00),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
