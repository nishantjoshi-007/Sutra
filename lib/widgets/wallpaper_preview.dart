import 'dart:io';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:photo_view/photo_view.dart';

/// The three preview modes for a generated wallpaper.
enum PreviewMode { clean, overlay, textInImage }

class WallpaperPreview extends StatefulWidget {
  final String? cleanImagePath;
  final String? overlayImagePath;
  final String? textInImagePath;
  final bool isLoading;

  const WallpaperPreview({
    super.key,
    this.cleanImagePath,
    this.overlayImagePath,
    this.textInImagePath,
    this.isLoading = false,
  });

  @override
  WallpaperPreviewState createState() => WallpaperPreviewState();
}

class WallpaperPreviewState extends State<WallpaperPreview> {
  PreviewMode _mode = PreviewMode.clean;

  /// Returns the list of modes that actually have distinct image paths.
  List<PreviewMode> get _availableModes {
    final modes = <PreviewMode>[];
    if (widget.cleanImagePath != null) modes.add(PreviewMode.clean);
    if (widget.overlayImagePath != null &&
        widget.overlayImagePath != widget.cleanImagePath) {
      modes.add(PreviewMode.overlay);
    }
    if (widget.textInImagePath != null &&
        widget.textInImagePath!.isNotEmpty &&
        widget.textInImagePath != widget.cleanImagePath) {
      modes.add(PreviewMode.textInImage);
    }
    return modes;
  }

  bool get _canToggle => _availableModes.length > 1;

  /// Cycle to the next available mode.
  void _cycleMode() {
    final modes = _availableModes;
    if (modes.length <= 1) return;
    final idx = modes.indexOf(_mode);
    final next = (idx + 1) % modes.length;
    setState(() => _mode = modes[next]);
  }

  String? _pathForMode(PreviewMode mode) {
    switch (mode) {
      case PreviewMode.clean:
        return widget.cleanImagePath;
      case PreviewMode.overlay:
        return widget.overlayImagePath;
      case PreviewMode.textInImage:
        return widget.textInImagePath;
    }
  }

  /// The path currently being displayed (used for setting wallpaper).
  String? get currentImagePath {
    final path = _pathForMode(_mode);
    if (path != null && File(path).existsSync()) return path;
    // Fallback
    return widget.cleanImagePath;
  }

  IconData get _modeIcon {
    switch (_mode) {
      case PreviewMode.clean:
        return Icons.image_outlined;
      case PreviewMode.overlay:
        return Icons.layers;
      case PreviewMode.textInImage:
        return Icons.auto_fix_high;
    }
  }

  String get _modeLabel {
    switch (_mode) {
      case PreviewMode.clean:
        return 'clean'.tr();
      case PreviewMode.overlay:
        return 'overlay'.tr();
      case PreviewMode.textInImage:
        return 'in_image'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildImage(theme),
            if (currentImagePath != null && !widget.isLoading)
              Positioned(
                right: 8,
                bottom: 8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_canToggle)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: _cycleMode,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _modeIcon,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _modeLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Material(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _openFullScreen(context),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.fullscreen,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(ThemeData theme) {
    if (widget.isLoading) {
      return Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                'generating'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final path = _pathForMode(_mode);

    if (path == null || !File(path).existsSync()) {
      return Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.image_outlined,
                size: 64,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),
              Text(
                'no_wallpapers_yet'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  void _openFullScreen(BuildContext context) {
    final path = currentImagePath;
    if (path == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImageViewer(imagePath: path),
      ),
    );
  }
}

class _FullScreenImageViewer extends StatelessWidget {
  final String imagePath;

  const _FullScreenImageViewer({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: PhotoView(
        imageProvider: FileImage(File(imagePath)),
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 3,
        backgroundDecoration: const BoxDecoration(color: Colors.black),
      ),
    );
  }
}
