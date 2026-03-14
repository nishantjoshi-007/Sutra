import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sutra/models/art_style.dart';

class StylePickerScreen extends StatelessWidget {
  final ArtStyle currentStyle;

  const StylePickerScreen({super.key, required this.currentStyle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('art_style'.tr())),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.7,
        ),
        itemCount: ArtStyle.values.length,
        itemBuilder: (context, index) {
          final style = ArtStyle.values[index];
          final isSelected = style == currentStyle;

          return GestureDetector(
            onTap: () => Navigator.pop(context, style),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                  width: 3,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.3,
                          ),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Preview image placeholder (use colored gradient as placeholder)
                    Container(
                      decoration: BoxDecoration(
                        gradient: _getStyleGradient(style),
                      ),
                      child: Center(
                        child: Icon(
                          _getStyleIcon(style),
                          size: 48,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),

                    // Bottom label
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.8),
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              style.nameKey.tr(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              style.descKey.tr(),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 10,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Selected checkmark
                    if (isSelected)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check,
                            size: 16,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  LinearGradient _getStyleGradient(ArtStyle style) {
    switch (style) {
      case ArtStyle.indianMiniature:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B4513), Color(0xFFDAA520), Color(0xFF800020)],
        );
      case ArtStyle.etherealCosmic:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D1B2A), Color(0xFF1B2838), Color(0xFF2C1654)],
        );
      case ArtStyle.watercolor:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF87CEEB), Color(0xFFDEB887), Color(0xFFF5DEB3)],
        );
      // case ArtStyle.modernMinimal:
      //   return const LinearGradient(
      //     begin: Alignment.topCenter,
      //     end: Alignment.bottomCenter,
      //     colors: [Color(0xFFF5F5DC), Color(0xFFFF9933), Color(0xFF000080)],
      //   );
      case ArtStyle.mandala:
        return const LinearGradient(
          begin: Alignment.center,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4B0082), Color(0xFF800080), Color(0xFFFFD700)],
        );
      // case ArtStyle.warliFolkArt:
      //   return const LinearGradient(
      //     begin: Alignment.topCenter,
      //     end: Alignment.bottomCenter,
      //     colors: [Color(0xFFA0522D), Color(0xFF8B4513), Color(0xFF654321)],
      //   );
      case ArtStyle.templeStonCarving:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD2B48C), Color(0xFFC4A882), Color(0xFF8B7355)],
        );
    }
  }

  IconData _getStyleIcon(ArtStyle style) {
    switch (style) {
      case ArtStyle.indianMiniature:
        return Icons.brush;
      case ArtStyle.etherealCosmic:
        return Icons.auto_awesome;
      case ArtStyle.watercolor:
        return Icons.water_drop;
      // case ArtStyle.modernMinimal:
      //   return Icons.crop_square;
      case ArtStyle.mandala:
        return Icons.all_inclusive;
      // case ArtStyle.warliFolkArt:
      //   return Icons.people;
      case ArtStyle.templeStonCarving:
        return Icons.temple_hindu;
    }
  }
}
