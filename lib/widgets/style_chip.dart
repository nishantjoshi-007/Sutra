import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sutra/models/art_style.dart';

class StyleChip extends StatelessWidget {
  final ArtStyle style;
  final bool isSelected;
  final VoidCallback onTap;

  const StyleChip({
    super.key,
    required this.style,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        child: Center(
          child: Text(
            style.nameKey.tr(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

class StyleChipRow extends StatelessWidget {
  final ArtStyle selectedStyle;
  final ValueChanged<ArtStyle> onStyleChanged;
  final VoidCallback? onSeeAll;
  final ArtStyle? preferredStyle;

  const StyleChipRow({
    super.key,
    required this.selectedStyle,
    required this.onStyleChanged,
    this.onSeeAll,
    this.preferredStyle,
  });

  List<ArtStyle> _getOrderedStyles() {
    final styles = List<ArtStyle>.from(ArtStyle.values);
    // Move preferred style (or default) to the front
    final styleToFirst = preferredStyle ?? ArtStyle.indianMiniature;
    styles.removeWhere((s) => s == styleToFirst);
    return [styleToFirst, ...styles];
  }

  @override
  Widget build(BuildContext context) {
    final orderedStyles = _getOrderedStyles();

    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          ...orderedStyles.map(
            (style) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: StyleChip(
                style: style,
                isSelected: style == selectedStyle,
                onTap: () => onStyleChanged(style),
              ),
            ),
          ),
          if (onSeeAll != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: onSeeAll,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'see_all'.tr(),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
