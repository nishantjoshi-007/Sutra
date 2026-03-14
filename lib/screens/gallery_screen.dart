import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:hive/hive.dart';
import 'package:photo_view/photo_view.dart';

import 'package:sutra/models/art_style.dart';
import 'package:sutra/models/wallpaper_record.dart';
import 'package:sutra/services/compositor_service.dart';
import 'package:sutra/services/verse_tracker.dart';
import 'package:sutra/services/wallpaper_service.dart';
import 'package:sutra/widgets/wallpaper_target_sheet.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<WallpaperRecord> _records = [];
  ArtStyle? _filterStyle;
  late final StreamSubscription<BoxEvent> _boxSubscription;
  bool _isSelectionMode = false;
  Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadRecords();
    _boxSubscription = Hive.box('wallpaperHistory').watch().listen((_) {
      _loadRecords();
    });
  }

  @override
  void dispose() {
    _boxSubscription.cancel();
    super.dispose();
  }

  void _loadRecords() {
    final box = Hive.box('wallpaperHistory');
    final records = <WallpaperRecord>[];

    for (final key in box.keys) {
      try {
        final data = box.get(key);
        if (data != null) {
          records.add(
            WallpaperRecord.fromJson(Map<String, dynamic>.from(data as Map)),
          );
        }
      } catch (_) {
        // Skip corrupted entries
      }
    }

    // Sort newest first
    records.sort((a, b) => b.dateGenerated.compareTo(a.dateGenerated));

    setState(() => _records = records);
  }

  List<WallpaperRecord> get _filteredRecords {
    if (_filterStyle == null) return _records;
    return _records.where((r) => r.artStyle == _filterStyle).toList();
  }

  Future<bool> _deleteRecord(WallpaperRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('delete'.tr()),
        content: Text('delete_confirm_permanent'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );

    if (confirm != true) return false;

    await CompositorService().deleteWallpaper(
      record.cleanImagePath,
      record.verseImagePath,
      record.textInImagePath.isNotEmpty ? record.textInImagePath : null,
    );

    // Unmark the verse so it can be picked again
    final verseTracker = VerseTracker();
    await verseTracker.init();
    await verseTracker.unmarkUsed(record.chapter, record.verseNumber);

    final box = Hive.box('wallpaperHistory');
    await box.delete(record.id);
    _loadRecords();
    return true;
  }

  Future<void> _deleteMultipleRecords(List<WallpaperRecord> records) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('delete_multiple'.tr()),
        content: Text(
          'delete_confirm_multiple'.tr(args: [records.length.toString()]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    for (final record in records) {
      await CompositorService().deleteWallpaper(
        record.cleanImagePath,
        record.verseImagePath,
        record.textInImagePath.isNotEmpty ? record.textInImagePath : null,
      );

      final verseTracker = VerseTracker();
      await verseTracker.init();
      await verseTracker.unmarkUsed(record.chapter, record.verseNumber);

      final box = Hive.box('wallpaperHistory');
      await box.delete(record.id);
    }

    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
    _loadRecords();
  }

  void _toggleSelection(String recordId) {
    setState(() {
      if (_selectedIds.contains(recordId)) {
        _selectedIds.remove(recordId);
      } else {
        _selectedIds.add(recordId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      final records = _filteredRecords;
      _selectedIds = {for (final r in records) r.id};
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final records = _filteredRecords;
    final selectedRecords = records
        .where((r) => _selectedIds.contains(r.id))
        .toList();

    return SafeArea(
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                if (_isSelectionMode)
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _clearSelection,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  )
                else
                  Expanded(
                    child: Text(
                      'gallery'.tr(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (_isSelectionMode)
                  Expanded(
                    child: Text(
                      '${_selectedIds.length}/${records.length}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  Text(
                    '${_records.length}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                if (_isSelectionMode && _selectedIds.length == records.length)
                  TextButton(
                    onPressed: _clearSelection,
                    child: Text('deselect_all'.tr()),
                  )
                else if (_isSelectionMode)
                  TextButton(
                    onPressed: _selectAll,
                    child: Text('select_all'.tr()),
                  ),
              ],
            ),
          ),

          // Filter chips
          if (!_isSelectionMode)
            Container(
              height: 36,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChip(
                    label: 'filter_all'.tr(),
                    isSelected: _filterStyle == null,
                    onTap: () => setState(() => _filterStyle = null),
                  ),
                  ...ArtStyle.values.map(
                    (style) => _FilterChip(
                      label: style.nameKey.tr(),
                      isSelected: _filterStyle == style,
                      onTap: () => setState(() => _filterStyle = style),
                    ),
                  ),
                ],
              ),
            ),

          // Grid
          Expanded(
            child: records.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.collections_outlined,
                          size: 64,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'no_wallpapers_yet'.tr(),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : MasonryGridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      final record = records[index];
                      final isSelected = _selectedIds.contains(record.id);
                      return _GalleryTile(
                        record: record,
                        isSelected: isSelected,
                        isSelectionMode: _isSelectionMode,
                        onTap: () {
                          if (_isSelectionMode) {
                            _toggleSelection(record.id);
                          } else {
                            _openViewer(record);
                          }
                        },
                        onLongPress: () {
                          setState(() => _isSelectionMode = true);
                          _toggleSelection(record.id);
                        },
                        onDelete: () => _deleteRecord(record),
                      );
                    },
                  ),
          ),

          // Delete action bar
          if (_isSelectionMode && _selectedIds.isNotEmpty)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _deleteMultipleRecords(selectedRecords),
                    icon: const Icon(Icons.delete),
                    label: Text(
                      'delete_selected'.tr(
                        args: [_selectedIds.length.toString()],
                      ),
                    ),
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openViewer(WallpaperRecord record) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _WallpaperViewer(
          record: record,
          onSetWallpaper: (target, path) async {
            final service = WallpaperService();
            final success = await service.setWallpaper(
              filePath: path,
              target: target,
            );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'wallpaper_set_success'.tr()
                        : 'wallpaper_set_failed'.tr(),
                  ),
                  backgroundColor: success
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          onDelete: () async {
            final deleted = await _deleteRecord(record);
            if (deleted && mounted) {
              Navigator.pop(context);
            }
          },
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isSelected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  final WallpaperRecord record;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;

  const _GalleryTile({
    required this.record,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = File(record.cleanImagePath);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            if (file.existsSync())
              Image.file(file, fit: BoxFit.cover)
            else
              Container(
                height: 200,
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(child: Icon(Icons.broken_image)),
              ),
            // Selection overlay
            if (isSelectionMode)
              Container(
                color: isSelected
                    ? Colors.black.withValues(alpha: 0.4)
                    : Colors.transparent,
              ),
            // Checkbox in top-right when in selection mode
            if (isSelectionMode)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : Colors.white.withValues(alpha: 0.7),
                  ),
                  child: Icon(
                    isSelected ? Icons.check : Icons.radio_button_unchecked,
                    color: isSelected
                        ? Colors.white
                        : theme.colorScheme.onSurface,
                    size: 24,
                  ),
                ),
              ),
            // Delete button in top-right when not in selection mode
            if (!isSelectionMode)
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red.shade700,
                    ),
                    padding: const EdgeInsets.all(6),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BG ${record.chapter}.${record.verseNumber}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      record.artStyle.nameKey.tr(),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 10,
                      ),
                    ),
                    if (record.insightText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          record.insightText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      )
                    else if (record.sanskritText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          record.sanskritText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 9,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WallpaperViewer extends StatefulWidget {
  final WallpaperRecord record;
  final void Function(WallpaperTarget target, String path) onSetWallpaper;
  final VoidCallback onDelete;

  const _WallpaperViewer({
    required this.record,
    required this.onSetWallpaper,
    required this.onDelete,
  });

  @override
  State<_WallpaperViewer> createState() => _WallpaperViewerState();
}

class _WallpaperViewerState extends State<_WallpaperViewer> {
  int _viewMode = 0; // 0: clean, 1: overlay, 2: text-in-image

  List<_ViewOption> get _viewOptions {
    final opts = <_ViewOption>[
      _ViewOption(
        path: widget.record.cleanImagePath,
        icon: Icons.image_outlined,
        label: 'clean'.tr(),
      ),
    ];
    if (widget.record.verseImagePath != widget.record.cleanImagePath) {
      opts.add(
        _ViewOption(
          path: widget.record.verseImagePath,
          icon: Icons.layers,
          label: 'overlay'.tr(),
        ),
      );
    }
    if (widget.record.textInImagePath.isNotEmpty &&
        widget.record.textInImagePath != widget.record.cleanImagePath) {
      opts.add(
        _ViewOption(
          path: widget.record.textInImagePath,
          icon: Icons.auto_fix_high,
          label: 'in_image'.tr(),
        ),
      );
    }
    return opts;
  }

  String get _currentPath {
    final opts = _viewOptions;
    if (_viewMode >= opts.length) return opts.first.path;
    return opts[_viewMode].path;
  }

  void _showVerseInfo(BuildContext context) {
    final record = widget.record;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'BG ${record.chapter}.${record.verseNumber}',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              // Sanskrit shloka
              if (record.sanskritText.isNotEmpty) ...[
                Text(
                  'Sanskrit',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    record.sanskritText,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontFamily: 'NotoSerifDevanagari',
                      height: 1.8,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // Translation
              if (record.verseText.isNotEmpty) ...[
                Text(
                  record.translationLanguage == 'hindi'
                      ? 'Hindi Translation'
                      : 'English Translation',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    record.verseText,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(height: 1.6),
                  ),
                ),
              ],
              // Wallpaper insight one-liner
              if (record.insightText.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Wallpaper Message',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.format_quote,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          record.insightText,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                record.artStyle.nameKey.tr(),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _canToggle => _viewOptions.length > 1;

  void _cycleMode() {
    final opts = _viewOptions;
    setState(() => _viewMode = (_viewMode + 1) % opts.length);
  }

  @override
  Widget build(BuildContext context) {
    final file = File(_currentPath);
    final opts = _viewOptions;
    final currentOpt = _viewMode < opts.length ? opts[_viewMode] : opts.first;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text('BG ${widget.record.chapter}.${widget.record.verseNumber}'),
        actions: [
          if (_canToggle)
            IconButton(
              icon: Icon(currentOpt.icon),
              color: Colors.white,
              tooltip: currentOpt.label,
              onPressed: _cycleMode,
            ),
          if (widget.record.sanskritText.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'Verse Info',
              onPressed: () => _showVerseInfo(context),
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: widget.onDelete,
          ),
        ],
      ),
      body: file.existsSync()
          ? PhotoView(
              imageProvider: FileImage(file),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 2,
            )
          : const Center(
              child: Icon(Icons.broken_image, size: 64, color: Colors.white24),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: () async {
              final target = await WallpaperTargetSheet.show(context);
              if (target != null) {
                widget.onSetWallpaper(target, _currentPath);
              }
            },
            icon: const Icon(Icons.wallpaper),
            label: Text('set_wallpaper'.tr()),
          ),
        ),
      ),
    );
  }
}

class _ViewOption {
  final String path;
  final IconData icon;
  final String label;

  const _ViewOption({
    required this.path,
    required this.icon,
    required this.label,
  });
}
