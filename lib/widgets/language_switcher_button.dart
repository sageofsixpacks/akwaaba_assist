import 'package:flutter/material.dart';
import '../models/app_language.dart';

/// Manual English (`eng`) and Twi (`twi`) toggle widget (AGENTS.md Rule 4).
/// Also includes an info tooltip noting schema readiness for Ga (`gaa`),
/// Ewe (`ewe`), and Hausa (`hau`).
class LanguageSwitcherButton extends StatelessWidget {
  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  const LanguageSwitcherButton({
    super.key,
    required this.currentLanguage,
    required this.onLanguageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SegmentedButton<String>(
      key: const Key('language_switcher_segmented_button'),
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        textStyle: WidgetStatePropertyAll(
          theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      segments: const [
        ButtonSegment<String>(
          value: AppLanguage.english,
          label: Text('ENG'),
          tooltip: 'Switch to English (eng)',
        ),
        ButtonSegment<String>(
          value: AppLanguage.twi,
          label: Text('TWI'),
          tooltip: 'Switch to Twi / Akan (twi)',
        ),
      ],
      selected: {currentLanguage},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) {
          onLanguageChanged(selection.first);
        }
      },
    );
  }
}
