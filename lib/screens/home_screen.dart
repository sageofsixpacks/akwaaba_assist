import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../features/settings/settings_screen.dart';
import '../models/app_language.dart';
import '../models/public_service_model.dart';
import '../providers/akwaaba_provider.dart';
import '../providers/language_provider.dart';
import '../widgets/language_switcher_button.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/service_card_widget.dart';
import '../widgets/trust_disclaimer_card.dart';
import 'active_listening_screen.dart';
import 'confirmation_gate_screen.dart';
import 'service_guidance_screen.dart';

/// Main Navigation Shell & Home Dashboard for Akwaaba Assist.
///
/// Features:
/// 1. 4-tab Bottom Navigation Bar: `Home`, `Services`, `Saved` (offline/bookmarked
///    guidance), and `Settings`.
/// 2. Top bar with instant English/Twi toggle pill and live Online/Offline badge.
/// 3. Home Hero section: "How can I help you today?" (with Twi translation),
///    prominent central "Tap to ask" microphone button, and "Type a question..."
///    search bar directly below for text fallback.
/// 4. 2-column "Popular Services" grid for NHIS, Ghana Card, Passport, DVLA,
///    ECG, and SSNIT — tapping any card opens real curated guidance.
/// 5. Persistent bottom disclaimer card ("Student Prototype: Akwaaba Assist is
///    an academic project...").
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _quickQueryController = TextEditingController();
  int _selectedTabIndex = 0;

  @override
  void dispose() {
    _quickQueryController.dispose();
    super.dispose();
  }

  void _syncLanguageChange(BuildContext context, String newLang) {
    context.read<AkwaabaProvider>().setLanguage(newLang);
    context.read<LanguageProvider?>()?.setLanguage(newLang);
  }

  Future<void> _routeThroughConfirmationGate(
    BuildContext context,
    AkwaabaProvider provider,
    String queryTranscript,
  ) async {
    final sanitized = provider.prepareConfirmationGate(queryTranscript);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConfirmationGateScreen(
          initialTranscript: sanitized,
          hadRedactedIds: provider.pendingQueryHadRedactedIds,
        ),
      ),
    );
  }

  Future<void> _handleVoiceButtonTap(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActiveListeningScreen(
          fallbackSimulatedTranscript: _quickQueryController.text.trim().isEmpty
              ? null
              : _quickQueryController.text.trim(),
        ),
      ),
    );
  }

  void _openServiceGuidance(
    BuildContext context,
    PublicServiceModel service, {
    GuidanceIntent initialIntent = GuidanceIntent.procedures,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServiceGuidanceScreen(
          service: service,
          initialIntent: initialIntent,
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

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Akwaaba Assist',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(width: 8),
                // Live Online / Offline Status Badge in Top Bar
                Container(
                  key: const Key('home_connectivity_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: provider.isOnline
                        ? AppTheme.deepTealContainer
                        : Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: provider.isOnline
                          ? AppTheme.deepTealPrimary
                          : Colors.amber.shade800,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        provider.isOnline
                            ? Icons.wifi_rounded
                            : Icons.wifi_off_rounded,
                        size: 12,
                        color: provider.isOnline
                            ? AppTheme.deepTealPrimary
                            : Colors.amber.shade900,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        provider.isOnline ? 'Online' : 'Offline',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: provider.isOnline
                              ? AppTheme.deepTealPrimary
                              : Colors.amber.shade900,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Text(
              isTwi
                  ? 'Ghana Aban Dwumadie Akwankyerɛfoɔ'
                  : 'Ghana Public Services Voice Assistant',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('home_sync_refresh_button'),
            tooltip: isTwi
                ? 'Yɛ Akwankyerɛ Foforɔ (Firestore Sync)'
                : 'Refresh & Sync Guidance',
            onPressed:
                provider.isSyncing ? null : () => provider.refreshAndSync(),
            icon: provider.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageSwitcherButton(
              currentLanguage: lang,
              onLanguageChanged: (newLang) =>
                  _syncLanguageChange(context, newLang),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedTabIndex,
          children: [
            _buildHomeDashboardTab(context, provider, lang, isTwi, theme),
            _buildServicesDirectoryTab(context, provider, lang, isTwi, theme),
            _buildSavedOfflineTab(context, provider, lang, isTwi, theme),
            const SettingsScreen(showAppBar: false),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('main_bottom_nav_bar'),
        selectedIndex: _selectedTabIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        destinations: [
          NavigationDestination(
            key: const Key('nav_tab_home'),
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: isTwi ? 'Fie (Home)' : 'Home',
          ),
          NavigationDestination(
            key: const Key('nav_tab_services'),
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: isTwi ? 'Dwumadie' : 'Services',
          ),
          NavigationDestination(
            key: const Key('nav_tab_saved'),
            icon: const Icon(Icons.bookmark_border_rounded),
            selectedIcon: const Icon(Icons.bookmark_rounded),
            label: isTwi ? 'Deɛ Woakora' : 'Saved',
          ),
          NavigationDestination(
            key: const Key('nav_tab_settings'),
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: isTwi ? 'Nhyehyɛeɛ' : 'Settings',
          ),
        ],
      ),
    );
  }

  /// Tab 0: Home Dashboard
  Widget _buildHomeDashboardTab(
    BuildContext context,
    AkwaabaProvider provider,
    String lang,
    bool isTwi,
    ThemeData theme,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OfflineStatusBanner(
          isOnline: provider.isOnline,
          languageCode: lang,
        ),

        // Hero Section: "How can I help you today?" + Central "Tap to ask" Mic + "Type a question..." Search Bar
        Card(
          key: const Key('voice_assistant_hero_card'),
          elevation: 0,
          color: AppTheme.deepTealContainer.withOpacity(0.55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: AppTheme.deepTealPrimary.withOpacity(0.25),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  isTwi
                      ? 'Sɛn na mɛtumi aboa wo nnɛ?'
                      : 'How can I help you today?',
                  key: const Key('home_hero_headline'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppTheme.highContrastInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isTwi
                      ? 'How can I help you today? • Kasa wɔ Twi anaa Borɔfo mu'
                      : 'Speak in Twi, English, or mixed Twi-English — or type below',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.mutedInk,
                  ),
                ),

                const SizedBox(height: 16),

                // Prominent Central "Tap to ask" Microphone Button
                FilledButton.icon(
                  key: const Key('home_voice_mic_button'),
                  onPressed: provider.isTranscribing
                      ? null
                      : () => _handleVoiceButtonTap(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.deepTealPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.mic_rounded, size: 24),
                  label: Text(
                    isTwi ? 'Tap to ask / Mia Ha Kasa' : 'Tap to ask',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // "Type a question..." Search Bar directly below for text fallback
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('home_query_text_field'),
                        controller: _quickQueryController,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppTheme.creamCardSurface,
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          hintText: isTwi
                              ? 'Type a question... (e.g. NHIS *929#)...'
                              : 'Type a question...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppTheme.subtleBorder,
                            ),
                          ),
                        ),
                        onSubmitted: (value) => _routeThroughConfirmationGate(
                          context,
                          provider,
                          value,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('home_ask_confirm_button'),
                      onPressed: () => _routeThroughConfirmationGate(
                        context,
                        provider,
                        _quickQueryController.text,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.warmGoldAccent,
                        foregroundColor: AppTheme.highContrastInk,
                      ),
                      child: Text(
                        isTwi ? 'Bisa' : 'Ask',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // 2-Column "Popular Services" Grid (6 Bounded Public Services)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isTwi ? 'Popular Services / Dwumadibea 6' : 'Popular Services',
              key: const Key('popular_services_heading'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              isTwi ? 'Botaeɛ 4 Biara' : '6 Verified Services',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppTheme.deepTealPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        GridView.builder(
          key: const Key('popular_services_grid'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: provider.services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, index) {
            final service = provider.services[index];
            return ServiceCardWidget(
              service: service,
              languageCode: lang,
              onTap: () => _openServiceGuidance(context, service),
            );
          },
        ),

        const SizedBox(height: 20),

        // Persistent Bottom Disclaimer Card
        Container(
          key: const Key('home_persistent_disclaimer_card'),
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.warmGoldContainer.withOpacity(0.75),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.warmGoldAccent.withOpacity(0.55),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF422E00),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Student Prototype: Akwaaba Assist is an academic project. Always verify fees, procedures, and instructions directly with accredited institutional offices.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF422E00),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),

        TrustDisclaimerCard(
          officialSourceUrl: 'https://www.ghana.gov.gh',
          lastVerifiedDate: '2026-10-15',
          disclaimerText: provider.disclaimer,
          languageCode: lang,
        ),
      ],
    );
  }

  /// Tab 1: Full 6-Service Directory with 4-Intent Quick Launch Chips
  Widget _buildServicesDirectoryTab(
    BuildContext context,
    AkwaabaProvider provider,
    String lang,
    bool isTwi,
    ThemeData theme,
  ) {
    return ListView(
      key: const Key('services_directory_tab_view'),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          isTwi
              ? 'Ghana Aban Dwumadibea 6 No Nyinaa'
              : 'All 6 Supported Ghanaian Public Services',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isTwi
              ? 'Mia botaeɛ biara so (Ɔkwan, Nkrataa, Sika, Adwumayɛbea) hwɛ akwankyerɛ.'
              : 'Tap any service or jump straight to Procedures, Documents, Fees, or Centres.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        ...provider.services.map(
          (service) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${service.code} — ${service.localizedName(lang)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          provider.isServiceSaved(service.id)
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: AppTheme.deepTealPrimary,
                        ),
                        onPressed: () =>
                            provider.toggleSavedService(service.id),
                      ),
                    ],
                  ),
                  Text(
                    service.localizedDescription(lang),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: GuidanceIntent.values
                        .map(
                          (intent) => ActionChip(
                            label: Text(intent.localizedLabel(lang)),
                            onPressed: () => _openServiceGuidance(
                              context,
                              service,
                              initialIntent: intent,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Tab 2: Saved / Offline Bookmarked Guidance
  Widget _buildSavedOfflineTab(
    BuildContext context,
    AkwaabaProvider provider,
    String lang,
    bool isTwi,
    ThemeData theme,
  ) {
    final savedServices = provider.services
        .where((s) => provider.isServiceSaved(s.id))
        .toList(growable: false);

    return ListView(
      key: const Key('saved_offline_tab_view'),
      padding: const EdgeInsets.all(16),
      children: [
        OfflineStatusBanner(
          isOnline: provider.isOnline,
          languageCode: lang,
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.deepTealContainer.withOpacity(0.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.offline_pin_rounded,
                color: AppTheme.deepTealPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isTwi
                      ? 'Akwankyerɛ 24 ne Twi audio 24 wɔ wo foonu so (Hive Offline Cache).'
                      : 'All 24 verified guides & 24 Twi audio clips are cached offline in Hive.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.highContrastInk,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isTwi ? 'Akwankyerɛ a Woakora (Saved)' : 'Bookmarked Services',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        if (savedServices.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                isTwi
                    ? 'Wonnya nkoraa dwumadibea biara. Mia bookmark ahyɛnsodeɛ no so wɔ dwumadibea biara so.'
                    : 'No services bookmarked yet. Tap the bookmark icon on any guidance screen to pin it here.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else
          ...savedServices.map(
            (service) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(
                  Icons.bookmark_rounded,
                  color: AppTheme.deepTealPrimary,
                ),
                title: Text(
                  service.localizedName(lang),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${service.officialSourceUrl} • Verified ${service.lastVerifiedDate}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openServiceGuidance(context, service),
              ),
            ),
          ),
      ],
    );
  }
}
