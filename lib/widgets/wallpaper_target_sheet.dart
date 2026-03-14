import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sutra/services/wallpaper_service.dart';

class WallpaperTargetSheet extends StatelessWidget {
  final ValueChanged<WallpaperTarget> onSelected;

  const WallpaperTargetSheet({super.key, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'set_wallpaper'.tr(),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          _buildOption(
            context,
            icon: Icons.phone_android,
            label: 'home_screen'.tr(),
            target: WallpaperTarget.home,
          ),
          const SizedBox(height: 12),
          _buildOption(
            context,
            icon: Icons.lock_outline,
            label: 'lock_screen'.tr(),
            target: WallpaperTarget.lock,
          ),
          const SizedBox(height: 12),
          _buildOption(
            context,
            icon: Icons.wallpaper,
            label: 'both_screens'.tr(),
            target: WallpaperTarget.both,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required WallpaperTarget target,
  }) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: theme.colorScheme.surfaceContainerHighest,
      onTap: () {
        onSelected(target);
      },
    );
  }

  /// Show the bottom sheet and return the selected target.
  static Future<WallpaperTarget?> show(BuildContext context) {
    return showModalBottomSheet<WallpaperTarget>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WallpaperTargetSheet(
        onSelected: (target) => Navigator.pop(ctx, target),
      ),
    );
  }
}
