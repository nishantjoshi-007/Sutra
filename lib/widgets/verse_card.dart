import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sutra/models/verse.dart';

class VerseCard extends StatelessWidget {
  final Verse verse;
  final String language;
  final String? preferredAuthor;
  final bool showSanskrit;

  const VerseCard({
    super.key,
    required this.verse,
    required this.language,
    this.preferredAuthor,
    this.showSanskrit = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final translation = verse.getTranslation(
      language: language,
      preferredAuthor: preferredAuthor,
    );

    return Card(
      color: theme.colorScheme.surface.withValues(alpha: 0.9),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Verse reference
            Row(
              children: [
                Icon(
                  Icons.auto_stories,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '${'bhagavad_gita'.tr()} ${verse.ref}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Sanskrit shloka (collapsible)
            if (showSanskrit) ...[
              Text(
                verse.sanskrit,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              Divider(
                color: theme.colorScheme.primary.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 12),
            ],

            // Translation
            Text(
              translation,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
