import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_language.dart';

/// Mandatory Trust, Provenance & Privacy Footer displayed on EVERY guidance
/// screen (AGENTS.md Rule 6):
/// - Shows `official_source_url` (clickable via `url_launcher`)
/// - Shows `last_verified_date`
/// - Shows the non-government academic prototype disclaimer and privacy notice
///   ("Never collects Ghana Card PINs, passport numbers, or personal IDs").
class TrustDisclaimerCard extends StatelessWidget {
  final String officialSourceUrl;
  final String lastVerifiedDate;
  final String disclaimerText;
  final String languageCode;

  const TrustDisclaimerCard({
    super.key,
    required this.officialSourceUrl,
    required this.lastVerifiedDate,
    required this.disclaimerText,
    required this.languageCode,
  });

  Future<void> _openOfficialSource(BuildContext context) async {
    final uri = Uri.tryParse(officialSourceUrl);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Official Source: $officialSourceUrl')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTwi = languageCode == AppLanguage.twi;

    return Card(
      key: const Key('trust_disclaimer_card'),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isTwi
                        ? 'Aban Nhwehwɛmu Fibea ne Nokwaredi'
                        : 'Verified Source & Non-Government Notice',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  key: const Key('last_verified_date_chip'),
                  avatar: const Icon(Icons.event_available, size: 16),
                  label: Text(
                    isTwi
                        ? 'Da a Yɛhwɛɛ Mu: $lastVerifiedDate'
                        : 'Last Verified: $lastVerifiedDate',
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                ActionChip(
                  key: const Key('official_source_url_chip'),
                  avatar: const Icon(Icons.open_in_new, size: 16),
                  label: Text(
                    isTwi
                        ? 'Aban Fibea: $officialSourceUrl'
                        : 'Official Source: $officialSourceUrl',
                  ),
                  onPressed: () => _openOfficialSource(context),
                ),
              ],
            ),
            const Divider(height: 20),
            Text(
              disclaimerText,
              key: const Key('non_government_disclaimer_text'),
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.4,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
