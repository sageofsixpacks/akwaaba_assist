import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'language_selection_screen.dart';

/// Onboarding Step 1: Welcome Screen for Akwaaba Assist.
///
/// Wireframe elements:
/// - Top badge: "STUDENT PROTOTYPE • UPSA"
/// - Headline: "Welcome to Akwaaba Assist"
/// - Three clean feature rows: Speak, Understand, Find Guidance (6 Services)
/// - Full-width deep teal "Get started →" button
/// - Footer: "No account needed • 100% Free & Open" (AGENTS.md Rule 2)
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 40,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              // Top badge: "STUDENT PROTOTYPE • UPSA"
              Container(
                key: const Key('welcome_student_prototype_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.warmGoldContainer,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.warmGoldAccent.withOpacity(0.6),
                  ),
                ),
                child: Text(
                  'STUDENT PROTOTYPE • UPSA',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF422E00),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Brand Emblem + Headline
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppTheme.deepTealPrimary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.record_voice_over_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Welcome to Akwaaba Assist',
                key: const Key('welcome_headline'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppTheme.highContrastInk,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Verified public-service guidance for citizens across Ghana — designed for voice-first, offline-ready access.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppTheme.mutedInk,
                ),
              ),

              const SizedBox(height: 28),

              // Three clean feature rows
              const _WelcomeFeatureRow(
                key: Key('welcome_feature_speak'),
                icon: Icons.mic_rounded,
                title: 'Speak',
                subtitle: 'Voice-first in Twi or English',
              ),
              const SizedBox(height: 14),
              const _WelcomeFeatureRow(
                key: Key('welcome_feature_understand'),
                icon: Icons.auto_stories_outlined,
                title: 'Understand',
                subtitle: 'Plain language without jargon',
              ),
              const SizedBox(height: 14),
              const _WelcomeFeatureRow(
                key: Key('welcome_feature_guidance'),
                icon: Icons.account_balance_outlined,
                title: 'Find Guidance',
                subtitle:
                    '6 Services: NHIS, Ghana Card, Passport, DVLA, ECG, SSNIT',
              ),

              const Spacer(),

              // Full-width deep teal "Get started →" button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('welcome_get_started_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LanguageSelectionScreen(),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.deepTealPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Get started →',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Footer: "No account needed • 100% Free & Open"
              Center(
                child: Text(
                  'No account needed • 100% Free & Open',
                  key: const Key('welcome_no_account_footer'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppTheme.mutedInk,
                    fontWeight: FontWeight.w700,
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
    );
  }
}

class _WelcomeFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _WelcomeFeatureRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.creamCardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.subtleBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.deepTealContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.deepTealPrimary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.highContrastInk,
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
        ],
      ),
    );
  }
}
