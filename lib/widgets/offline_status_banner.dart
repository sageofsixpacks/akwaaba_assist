import 'package:flutter/material.dart';

import '../core/localization/app_strings.dart';

/// Offline status banner shown when the device has no active internet connection.
///
/// Reassures citizens that all 24 curated guidance entries (Hive cache) and
/// pre-generated Twi audio (`assets/audio/twi/`) work fully offline, while
/// clearly flagging that live voice queries require an internet connection.
class OfflineStatusBanner extends StatelessWidget {
  final bool isOnline;
  final String languageCode;

  const OfflineStatusBanner({
    super.key,
    required this.isOnline,
    required this.languageCode,
  });

  @override
  Widget build(BuildContext context) {
    if (isOnline) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);

    return Container(
      key: const Key('offline_status_banner'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade700),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.wifi_off_rounded,
            color: Colors.amber.shade900,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.offlineBannerTitle(languageCode),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.amber.shade900,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.offlineBannerBody(languageCode),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.brown.shade900,
                    fontWeight: FontWeight.w600,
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
