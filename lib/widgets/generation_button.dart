import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class GenerationButton extends StatelessWidget {
  final int remainingToday;
  final bool isGenerating;
  final VoidCallback? onPressed;

  const GenerationButton({
    super.key,
    required this.remainingToday,
    required this.isGenerating,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canGenerate = remainingToday > 0 && !isGenerating;

    return FilledButton.icon(
      onPressed: canGenerate ? onPressed : null,
      icon: isGenerating
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.onPrimary,
              ),
            )
          : const Icon(Icons.auto_awesome),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isGenerating ? 'generating'.tr() : 'generate_new'.tr(),
          ),
          if (!isGenerating) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: canGenerate
                    ? theme.colorScheme.onPrimary.withValues(alpha: 0.2)
                    : theme.colorScheme.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$remainingToday',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
