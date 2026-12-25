import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/app_language.dart';
import '../../providers/akwaaba_provider.dart';
import '../../providers/language_provider.dart';
import '../../widgets/language_switcher_button.dart';
import '../../widgets/offline_status_banner.dart';
import '../../widgets/trust_disclaimer_card.dart';
import '../feedback/anonymous_feedback_sheet.dart';

/// Dedicated Settings Screen (`SettingsScreen`) for Akwaaba Assist.
///
/// Includes:
/// 1. Instant Language Switcher (Twi / English) updating the app immediately.
/// 2. Offline cache status indicator and "Refresh / Sync Guidance" button.
/// 3. "About Akwaaba Assist" section with the UPSA interdisciplinary student
///    prototype notice and privacy statement (no government IDs or personal
///    records collected).
/// 4. Optional Anonymous Feedback entry point (1–5 rating + optional comment).
class SettingsScreen extends StatelessWidget {
  /// Set to `true` when pushed as a standalone route; `false` when embedded in
  /// [HomeScreen]'s Bottom Navigation Bar.
  final bool showAppBar;

  const SettingsScreen({
    super.key,
    this.showAppBar = false,
  });

  void _syncLanguage(BuildContext context, String newLang) {
    context.read<AkwaabaProvider>().setLanguage(newLang);
    context.read<LanguageProvider?>()?.setLanguage(newLang);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AkwaabaProvider>();
    final lang = provider.currentLanguage;
    final isTwi = lang == AppLanguage.twi;
    final theme = Theme.of(context);

    final content = SafeArea(
      child: ListView(
        key: const Key('settings_tab_view'),
        padding: const EdgeInsets.all(16),
        children: [
          OfflineStatusBanner(
            isOnline: provider.isOnline,
            languageCode: lang,
          ),

          Text(
            isTwi ? 'Nhyehyɛeɛ (Settings)' : 'Settings & Preferences',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),

          // 1. Language Switcher (Twi / English)
          Card(
            key: const Key('settings_language_card'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.translate_outlined,
                        color: AppTheme.deepTealPrimary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isTwi ? 'Kasa (Language)' : 'App Language (Twi / English)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You can change your language anytime in Settings without losing anything.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  LanguageSwitcherButton(
                    currentLanguage: lang,
                    onLanguageChanged: (newLang) =>
                        _syncLanguage(context, newLang),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 2. Offline Cache Status Indicator + "Refresh / Sync Guidance" Button
          Card(
            key: const Key('settings_offline_cache_status'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        provider.isOnline
                            ? Icons.cloud_done_outlined
                            : Icons.offline_pin_rounded,
                        color: AppTheme.deepTealPrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isTwi
                              ? 'Offline Cache & Firestore Sync'
                              : 'Offline Cache Status',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: provider.isOnline
                              ? AppTheme.deepTealContainer
                              : Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          provider.isOnline ? 'Online' : 'Offline Ready',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: provider.isOnline
                                ? AppTheme.deepTealPrimary
                                : Colors.amber.shade900,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isTwi
                        ? 'Akwankyerɛ ${provider.entries.length} ne Twi audio 24 wɔ Hive offline cache mu.'
                        : '${provider.entries.length} verified guidance entries & 24 Twi audio files cached offline in Hive.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (provider.pendingFeedbackCount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Queued anonymous feedback awaiting sync: ${provider.pendingFeedbackCount}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppTheme.deepTealPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      key: const Key('settings_refresh_sync_button'),
                      onPressed: provider.isSyncing
                          ? null
                          : () => provider.refreshAndSync(),
                      icon: provider.isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded, size: 18),
                      label: Text(
                        provider.isSyncing
                            ? (isTwi ? 'Resync...' : 'Syncing...')
                            : 'Refresh / Sync Guidance',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 3. Optional Anonymous Feedback Form Entry Point
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.rate_review_outlined,
                color: AppTheme.deepTealPrimary,
              ),
              title: Text(
                isTwi ? 'Ma Yɛn Nsusuiɛ (Anonymous Feedback)' : 'Give Anonymous Feedback',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                isTwi
                    ? '1–5 nkontabuo tiawa. Yɛnnye wo din, foonu nɔma, anaa ID.'
                    : 'Rate clarity (1–5) & share a short comment. Zero personal data collected.',
              ),
              trailing: FilledButton(
                key: const Key('settings_open_feedback_button'),
                onPressed: () => showAnonymousFeedbackDialog(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.deepTealPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Rate'),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 4. "About Akwaaba Assist" — UPSA Student Prototype Notice & Privacy Statement
          Card(
            key: const Key('settings_about_section'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.school_outlined,
                        color: AppTheme.deepTealPrimary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'About Akwaaba Assist',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isTwi
                        ? 'Akwaaba Assist yɛ University of Professional Studies, Accra (UPSA) interdisciplinary adesua nhwɛsoɔ a ɛboa Ghanafoɔ ma wɔnya NHIS, Ghana Card, Passport, DVLA, ECG, ne SSNIT ho akwankyerɛ.'
                        : 'Akwaaba Assist is a University of Professional Studies, Accra (UPSA) interdisciplinary student prototype designed to help citizens navigate 6 Ghanaian public services (NHIS, Ghana Card, Passport, DVLA, ECG, and SSNIT) in Twi and English.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.deepTealContainer.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Privacy Statement: 100% open & account-free. No login, no government IDs (Ghana Card PINs or Passport numbers), and no personal records are collected. Temporary voice clips are deleted immediately after transcription.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.highContrastInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          TrustDisclaimerCard(
            officialSourceUrl: 'https://www.ghana.gov.gh',
            lastVerifiedDate: '2026-10-15',
            disclaimerText: provider.disclaimer,
            languageCode: lang,
          ),
        ],
      ),
    );

    if (!showAppBar) return content;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: content,
    );
  }
}
