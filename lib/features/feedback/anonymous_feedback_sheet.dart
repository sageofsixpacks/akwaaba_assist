import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/app_language.dart';
import '../../providers/akwaaba_provider.dart';

/// Displays the optional Anonymous Feedback Form modal dialog.
///
/// Accessible from both [SettingsScreen] and [ServiceGuidanceScreen].
/// Collects ONLY a 1–5 usefulness/clarity rating and an optional short comment
/// (scrubbed by [PrivacySanitizer]) with NO name, phone number, or government IDs.
Future<void> showAnonymousFeedbackDialog(
  BuildContext context, {
  String? serviceId,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => AnonymousFeedbackDialog(serviceId: serviceId),
  );
}

class AnonymousFeedbackDialog extends StatefulWidget {
  final String? serviceId;

  const AnonymousFeedbackDialog({
    super.key,
    this.serviceId,
  });

  @override
  State<AnonymousFeedbackDialog> createState() =>
      _AnonymousFeedbackDialogState();
}

class _AnonymousFeedbackDialogState extends State<AnonymousFeedbackDialog> {
  final TextEditingController _commentController = TextEditingController();
  int _selectedRating = 5;
  bool _isSubmitting = false;
  String? _submittedMessage;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit(AkwaabaProvider provider) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final result = await provider.submitAnonymousFeedback(
      rating: _selectedRating,
      comment: _commentController.text,
      serviceId: widget.serviceId,
    );

    if (!mounted) return;
    final isTwi = provider.currentLanguage == AppLanguage.twi;
    setState(() {
      _isSubmitting = false;
      _submittedMessage = result.sentDirectlyToFirestore
          ? (isTwi
              ? 'Medaase! Yɛde wo nsusuiɛ akɔ Cloud Firestore.'
              : 'Thank you! Your anonymous feedback was saved.')
          : (isTwi
              ? 'Medaase! Yɛakora wo nsusuiɛ wɔ offline mu na yɛbɛmane no berɛ a intanɛt bɛba.'
              : 'Thank you! Saved offline and queued for sync when internet returns.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AkwaabaProvider>();
    final isTwi = provider.currentLanguage == AppLanguage.twi;
    final theme = Theme.of(context);

    return AlertDialog(
      key: const Key('anonymous_feedback_dialog'),
      backgroundColor: AppTheme.creamCardSurface,
      title: Row(
        children: [
          const Icon(
            Icons.rate_review_outlined,
            color: AppTheme.deepTealPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isTwi ? 'Nsusuiɛ (Anonymous Feedback)' : 'Anonymous Feedback',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_submittedMessage != null) ...[
              Container(
                key: const Key('feedback_submitted_confirmation'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.deepTealContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.deepTealPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submittedMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.highContrastInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Text(
                isTwi
                    ? 'Sɛn na akwankyerɛ yi boaa wo? (1 = Ɛmmoa, 5 = Ɛboa Paa)'
                    : 'How useful and clear was this guidance? (1–5)',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(5, (index) {
                  final starValue = index + 1;
                  final active = starValue <= _selectedRating;
                  return IconButton(
                    key: Key('feedback_star_$starValue'),
                    onPressed: () => setState(() => _selectedRating = starValue),
                    icon: Icon(
                      active ? Icons.star_rounded : Icons.star_border_rounded,
                      color: active ? AppTheme.warmGoldAccent : AppTheme.mutedInk,
                      size: 32,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('feedback_comment_field'),
                controller: _commentController,
                maxLines: 3,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: isTwi
                      ? 'Nsɛm tiawa (Optional comment)'
                      : 'Optional short comment',
                  hintText: isTwi
                      ? 'Twerɛ sɛnea yɛbɛtumi atu mpɔn...'
                      : 'Share how we can make this clearer...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                key: const Key('feedback_privacy_notice'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.warmGoldContainer.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isTwi
                      ? '100% Kokoam: Yɛnnye wo din, foonu nɔma, anaa Ghana Card/Passport nɔma biara.'
                      : '100% Anonymous: No name, phone number, or government ID is collected.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF422E00),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('feedback_close_button'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_submittedMessage != null ? 'Done' : 'Cancel'),
        ),
        if (_submittedMessage == null)
          FilledButton(
            key: const Key('feedback_submit_button'),
            onPressed: _isSubmitting ? null : () => _submit(provider),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.deepTealPrimary,
              foregroundColor: Colors.white,
            ),
            child: Text(_isSubmitting ? 'Saving...' : 'Submit Feedback'),
          ),
      ],
    );
  }
}
