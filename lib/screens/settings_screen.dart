import 'dart:async';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sutra/config/api_constants.dart';
import 'package:sutra/config/gemini_config.dart';
import 'package:sutra/models/art_style.dart';
import 'package:sutra/services/compositor_service.dart';
import 'package:sutra/services/rate_limiter.dart';
import 'package:sutra/services/verse_tracker.dart';
import 'package:sutra/services/wallpaper_service.dart';
import 'package:sutra/models/wallpaper_record.dart';
import 'package:sutra/screens/style_picker_screen.dart';
import 'package:sutra/services/api_key_service.dart';
import 'package:sutra/services/widget_service.dart';
import 'package:sutra/models/widget_style.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen> {
  late Box<dynamic> _settingsBox;
  final VerseTracker _verseTracker = VerseTracker();
  final RateLimiter _rateLimiter = RateLimiter();
  final CompositorService _compositorService = CompositorService();

  final ApiKeyService _apiKeyService = ApiKeyService();
  final WidgetService _widgetService = WidgetService();

  int _usedToday = 0;
  int _versesUsed = 0;
  int _dailyLimit = RateLimiter.defaultMaxPerDay;
  double _storageMB = 0;
  double _storageAllocationMB = 200;
  String _activeModelId = GeminiConfig.defaultModelId;
  ArtStyle _currentStyle = ArtStyle.indianMiniature;
  WallpaperTarget _wallpaperTarget = WallpaperTarget.both;
  bool _hasApiKey = false;
  WidgetStyle _widgetStyle = WidgetStyle.imageOneLiner;

  // Hive listener for auto-refresh when other pages change data
  late final StreamSubscription<BoxEvent> _historySubscription;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    // Auto-refresh when wallpaper history or verse tracker changes
    _historySubscription = Hive.box(
      'wallpaperHistory',
    ).watch().listen((_) => _loadSettings());
  }

  @override
  void dispose() {
    _historySubscription.cancel();
    super.dispose();
  }

  /// Called by MainNavigation when switching to the settings tab.
  void refresh() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    _settingsBox = Hive.box('settings');
    await _verseTracker.init();

    _activeModelId =
        _settingsBox.get(
              'geminiModel',
              defaultValue: GeminiConfig.defaultModelId,
            )
            as String;
    _currentStyle = ArtStyleExtension.fromName(
      _settingsBox.get('artStyle', defaultValue: 'indianMiniature') as String,
    );
    _wallpaperTarget = WallpaperTargetExtension.fromName(
      _settingsBox.get('wallpaperTarget', defaultValue: 'both') as String,
    );
    _storageAllocationMB =
        (_settingsBox.get('storageAllocationMB', defaultValue: 200.0) as num)
            .toDouble();
    _dailyLimit =
        (_settingsBox.get(
                  'dailyLimit',
                  defaultValue: RateLimiter.defaultMaxPerDay,
                )
                as num)
            .toInt();

    _usedToday = await _rateLimiter.usedToday();
    _versesUsed = _verseTracker.usedCount;
    _storageMB = await _compositorService.getStorageUsedMB();
    _hasApiKey = await _apiKeyService.hasGeminiApiKey();
    _widgetStyle = _widgetService.getSelectedStyle();

    setState(() {});
  }

  String _getPreferredAuthor(String language) {
    final key = 'preferredAuthor_$language';
    if (language == 'english') {
      return _settingsBox.get(
            key,
            defaultValue: ApiConstants.defaultEnglishAuthor,
          )
          as String;
    } else if (language == 'hindi') {
      return _settingsBox.get(
            key,
            defaultValue: ApiConstants.defaultHindiAuthor,
          )
          as String;
    }
    return '';
  }

  List<String> _getAuthorsForLanguage() {
    final lang = context.locale.languageCode;
    if (lang == 'hi') return ApiConstants.hindiAuthors;
    return ApiConstants.englishAuthors;
  }

  String _currentLanguageKey() {
    final lang = context.locale.languageCode;
    if (lang == 'hi') return 'hindi';
    return 'english';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Text(
            'settings'.tr(),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // --- Gemini API Key ---
          _SectionHeader(title: 'gemini_api_key'.tr()),
          _buildApiKeyTile(theme),
          const SizedBox(height: 20),

          // --- Language ---
          _SectionHeader(title: 'language'.tr()),
          _buildLanguagePicker(theme),
          const SizedBox(height: 20),

          // --- Translation Author ---
          _SectionHeader(title: 'translation_author'.tr()),
          _buildAuthorPicker(theme),
          const SizedBox(height: 20),

          // --- Wallpaper Target ---
          _SectionHeader(title: 'wallpaper_target'.tr()),
          _buildWallpaperTargetPicker(theme),
          const SizedBox(height: 20),

          // --- Art Style ---
          _SectionHeader(title: 'art_style'.tr()),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            tileColor: theme.colorScheme.surfaceContainerHighest,
            leading: Icon(Icons.palette, color: theme.colorScheme.primary),
            title: Text(_currentStyle.nameKey.tr()),
            subtitle: Text(_currentStyle.descKey.tr()),
            trailing: TextButton(
              onPressed: () async {
                final result = await Navigator.push<ArtStyle>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        StylePickerScreen(currentStyle: _currentStyle),
                  ),
                );
                if (result != null) {
                  _settingsBox.put('artStyle', result.name);
                  setState(() => _currentStyle = result);
                }
              },
              child: Text('change'.tr()),
            ),
          ),
          const SizedBox(height: 20),

          // --- Gemini Model ---
          _SectionHeader(title: 'gemini_model'.tr()),
          _buildModelPicker(theme),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'monthly_estimate'.tr(
                args: [GeminiConfig.estimateMonthlyCost(_activeModelId)],
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // --- Stats ---
          _SectionHeader(title: 'daily_limit'.tr()),
          _buildDailyLimitTile(theme),
          const SizedBox(height: 12),
          _SectionHeader(title: 'verse_progress'.tr()),
          _buildVerseProgress(theme),
          const SizedBox(height: 20),

          // --- Home Widget ---
          _SectionHeader(title: 'home_widget'.tr()),
          _buildWidgetStyleTile(theme),
          const SizedBox(height: 20),

          // --- Storage ---
          _SectionHeader(title: 'storage'.tr()),
          _buildStorageTile(theme),
          const SizedBox(height: 20),

          // --- Reset ---
          OutlinedButton.icon(
            onPressed: _resetVerseHistory,
            icon: const Icon(Icons.restart_alt),
            label: Text('reset_verse_history'.tr()),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: const BorderSide(color: Colors.orange),
            ),
          ),
          const SizedBox(height: 32),

          // --- About ---
          _SectionHeader(title: 'about'.tr()),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sutra',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'about_description'.tr(),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Text('credits'.tr(), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    '• ${'credits_gita_api'.tr()}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    '• ${'credits_gemini'.tr()}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApiKeyTile(ThemeData theme) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: _hasApiKey
          ? theme.colorScheme.surfaceContainerHighest
          : Colors.red.shade50,
      leading: Icon(
        _hasApiKey ? Icons.key : Icons.key_off,
        color: _hasApiKey ? theme.colorScheme.primary : Colors.red,
      ),
      title: Text(
        _hasApiKey ? 'api_key_configured'.tr() : 'api_key_not_set'.tr(),
      ),
      subtitle: _hasApiKey ? null : Text('api_key_not_set_hint'.tr()),
      trailing: TextButton(
        onPressed: () => _showApiKeyEditDialog(),
        child: Text(_hasApiKey ? 'change'.tr() : 'set_key'.tr()),
      ),
    );
  }

  Future<void> _showApiKeyEditDialog() async {
    final controller = TextEditingController();
    String? errorText;
    bool isValidating = false;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('gemini_api_key'.tr()),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('api_key_prompt'.tr()),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final uri = Uri.parse(
                          'https://aistudio.google.com/app/apikey',
                        );
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (e) {
                        // Ignore errors silently
                      }
                    },
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Get API Key from AI Studio'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    enabled: !isValidating,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      hintText: 'AIza...',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.key),
                      errorText: errorText,
                      errorMaxLines: 3,
                    ),
                    obscureText: true,
                    autofocus: true,
                    onChanged: (_) {
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                  ),
                  if (isValidating) ...[
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Text('Verifying API key…'),
                      ],
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isValidating ? null : () => Navigator.pop(ctx),
                  child: Text('cancel'.tr()),
                ),
                FilledButton(
                  onPressed: isValidating
                      ? null
                      : () async {
                          final key = controller.text.trim();
                          if (key.isEmpty) return;

                          setDialogState(() {
                            isValidating = true;
                            errorText = null;
                          });

                          final validationError =
                              await ApiKeyService.validateApiKey(key);

                          if (!ctx.mounted) return;

                          if (validationError != null) {
                            setDialogState(() {
                              isValidating = false;
                              errorText = validationError;
                            });
                          } else {
                            Navigator.pop(ctx, key);
                          }
                        },
                  child: Text('save'.tr()),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      await _apiKeyService.setGeminiApiKey(result);
      setState(() => _hasApiKey = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text('api_key_saved'.tr()),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildLanguagePicker(ThemeData theme) {
    final currentLang = context.locale.languageCode;
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'en', label: Text('English')),
        ButtonSegment(value: 'hi', label: Text('हिन्दी')),
      ],
      selected: {currentLang == 'hi' ? 'hi' : 'en'},
      onSelectionChanged: (selected) {
        context.setLocale(Locale(selected.first));
        setState(() {});
      },
    );
  }

  Widget _buildAuthorPicker(ThemeData theme) {
    final authors = _getAuthorsForLanguage();
    final langKey = _currentLanguageKey();
    final current = _getPreferredAuthor(langKey);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: authors.contains(current) ? current : authors.firstOrNull,
          items: authors
              .map((a) => DropdownMenuItem(value: a, child: Text(a)))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              _settingsBox.put('preferredAuthor_$langKey', value);
              setState(() {});
            }
          },
        ),
      ),
    );
  }

  Widget _buildWallpaperTargetPicker(ThemeData theme) {
    return SegmentedButton<WallpaperTarget>(
      segments: [
        ButtonSegment(
          value: WallpaperTarget.home,
          label: Text('home_screen'.tr()),
          icon: const Icon(Icons.phone_android, size: 16),
        ),
        ButtonSegment(
          value: WallpaperTarget.lock,
          label: Text('lock_screen'.tr()),
          icon: const Icon(Icons.lock_outline, size: 16),
        ),
        ButtonSegment(
          value: WallpaperTarget.both,
          label: Text('both_screens'.tr()),
          icon: const Icon(Icons.wallpaper, size: 16),
        ),
      ],
      selected: {_wallpaperTarget},
      onSelectionChanged: (selected) {
        _settingsBox.put('wallpaperTarget', selected.first.name);
        setState(() => _wallpaperTarget = selected.first);
      },
    );
  }

  Widget _buildModelPicker(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _activeModelId,
          items: GeminiConfig.availableModels.map((m) {
            return DropdownMenuItem(
              value: m.id,
              child: Row(
                children: [
                  Expanded(child: Text(m.label)),
                  Text(
                    m.costPerImage,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              _settingsBox.put('geminiModel', value);
              setState(() => _activeModelId = value);
            }
          },
        ),
      ),
    );
  }

  Widget _buildVerseProgress(ThemeData theme) {
    final progress = _versesUsed / ApiConstants.totalVerses;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_stories,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'verses_seen'.tr(args: ['$_versesUsed']),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(1)}%',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${ApiConstants.totalVerses - _versesUsed} verses remaining',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyLimitTile(ThemeData theme) {
    final remaining = _dailyLimit - _usedToday;
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: theme.colorScheme.surfaceContainerHighest,
      leading: Icon(Icons.today, color: theme.colorScheme.primary, size: 20),
      title: Text(
        'used_today'.tr(args: ['$_usedToday', '$_dailyLimit']),
        style: theme.textTheme.bodyMedium,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$remaining left',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.edit, size: 14, color: theme.colorScheme.primary),
        ],
      ),
      onTap: () => _showDailyLimitPicker(),
    );
  }

  void _showDailyLimitPicker() {
    final options = [3, 5, 10, 15, 20];
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'daily_limit'.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...options.map(
                (n) => ListTile(
                  title: Text('$n per day'),
                  trailing: n == _dailyLimit
                      ? Icon(
                          Icons.check,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    _settingsBox.put('dailyLimit', n);
                    setState(() => _dailyLimit = n);
                    Navigator.pop(ctx);
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWidgetStyleTile(ThemeData theme) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: theme.colorScheme.surfaceContainerHighest,
      leading: Icon(Icons.widgets_outlined, color: theme.colorScheme.primary),
      title: Text(_widgetStyle.nameKey.tr()),
      subtitle: Text(_widgetStyle.descKey.tr()),
      trailing: TextButton(
        onPressed: () => _showWidgetStylePicker(),
        child: Text('change'.tr()),
      ),
    );
  }

  void _showWidgetStylePicker() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'home_widget'.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...WidgetStyle.values.map(
                        (s) => ListTile(
                          leading: Icon(
                            s.hasImage
                                ? Icons.image_outlined
                                : Icons.text_fields,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(s.nameKey.tr()),
                          subtitle: Text(
                            s.descKey.tr(),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          trailing: s == _widgetStyle
                              ? Icon(
                                  Icons.check,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: () {
                            _widgetService.setSelectedStyle(s);
                            _widgetService.refreshWithStyle(s);
                            setState(() => _widgetStyle = s);
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStorageTile(ThemeData theme) {
    final usageRatio = _storageAllocationMB > 0
        ? _storageMB / _storageAllocationMB
        : 0.0;
    final showWarning = usageRatio >= 0.75;

    return GestureDetector(
      onTap: () => _showStorageAllocationPicker(),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: showWarning
              ? Colors.orange.shade50
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: showWarning
              ? Border.all(color: Colors.orange.shade300)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  showWarning ? Icons.warning_amber_rounded : Icons.storage,
                  color: showWarning
                      ? Colors.orange.shade700
                      : theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'storage_used_of'.tr(
                      args: [
                        _storageMB.toStringAsFixed(1),
                        _storageAllocationMB.toInt().toString(),
                      ],
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Icon(Icons.edit, size: 14, color: theme.colorScheme.primary),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: usageRatio.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                color: showWarning ? Colors.orange : null,
              ),
            ),
            if (showWarning) ...[
              const SizedBox(height: 8),
              Text(
                'storage_warning_hint'.tr(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showStorageAllocationPicker() {
    final options = [50.0, 100.0, 200.0, 500.0, 1000.0];
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'storage'.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...options.map(
                (mb) => ListTile(
                  title: Text('${mb.toInt()} MB'),
                  trailing: mb == _storageAllocationMB
                      ? Icon(
                          Icons.check,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    _settingsBox.put('storageAllocationMB', mb);
                    setState(() => _storageAllocationMB = mb);
                    Navigator.pop(ctx);
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _resetVerseHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('reset_verse_history'.tr()),
        content: Text('reset_confirm_full'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text('confirm'.tr()),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Reset verse tracker
    await _verseTracker.resetHistory();

    // Delete all gallery images and records
    final historyBox = Hive.box('wallpaperHistory');
    for (final key in historyBox.keys.toList()) {
      try {
        final data = historyBox.get(key);
        if (data != null) {
          final record = WallpaperRecord.fromJson(
            Map<String, dynamic>.from(data as Map),
          );
          await _compositorService.deleteWallpaper(
            record.cleanImagePath,
            record.verseImagePath,
            record.textInImagePath.isNotEmpty ? record.textInImagePath : null,
          );
        }
      } catch (_) {}
    }
    await historyBox.clear();

    _storageMB = await _compositorService.getStorageUsedMB();
    setState(() => _versesUsed = 0);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('reset_done'.tr()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
