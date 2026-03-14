import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import 'package:sutra/models/art_style.dart';
import 'package:sutra/models/verse.dart';
import 'package:sutra/models/wallpaper_record.dart';
import 'package:sutra/services/gita_service.dart';
import 'package:sutra/services/gemini_service.dart';
import 'package:sutra/services/prompt_service.dart';
import 'package:sutra/services/compositor_service.dart';
import 'package:sutra/services/rate_limiter.dart';
import 'package:sutra/services/verse_tracker.dart';
import 'package:sutra/services/wallpaper_service.dart';
import 'package:sutra/widgets/verse_card.dart';
import 'package:sutra/widgets/wallpaper_preview.dart';
import 'package:sutra/widgets/style_chip.dart';
import 'package:sutra/widgets/generation_button.dart';
import 'package:sutra/widgets/wallpaper_target_sheet.dart';
import 'package:sutra/services/api_key_service.dart';
import 'package:sutra/services/widget_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GitaService _gitaService = GitaService();
  final GeminiService _geminiService = GeminiService();
  final PromptService _promptService = PromptService();
  final CompositorService _compositorService = CompositorService();
  final RateLimiter _rateLimiter = RateLimiter();
  final VerseTracker _verseTracker = VerseTracker();
  final WallpaperService _wallpaperService = WallpaperService();
  final WidgetService _widgetService = WidgetService();

  bool _isGenerating = false;
  int _remainingToday = 5;
  Verse? _currentVerse;
  String? _cleanImagePath;
  String? _overlayImagePath;
  String? _textInImagePath;
  ArtStyle _selectedStyle = ArtStyle.indianMiniature;
  ArtStyle _preferredStyle =
      ArtStyle.indianMiniature; // Track the default preferred style
  final GlobalKey<WallpaperPreviewState> _previewKey =
      GlobalKey<WallpaperPreviewState>();

  // Per-style session cache so switching back restores the generated image
  final Map<ArtStyle, _StyleCache> _styleCache = {};

  // Hive box listeners for cross-page sync
  late final StreamSubscription<BoxEvent> _historySubscription;
  late final StreamSubscription<BoxEvent> _settingsSubscription;

  @override
  void initState() {
    super.initState();
    _initServices();
    // Listen to wallpaperHistory changes (e.g. deletions from gallery)
    _historySubscription = Hive.box(
      'wallpaperHistory',
    ).watch().listen((_) => _syncFromHistory());
    // Listen to settings changes (e.g. art style preference changed)
    _settingsSubscription = Hive.box(
      'settings',
    ).watch().listen((_) => _syncPreferredStyle());
  }

  @override
  void dispose() {
    _historySubscription.cancel();
    _settingsSubscription.cancel();
    super.dispose();
  }

  Future<void> _initServices() async {
    await _geminiService.init();
    await _verseTracker.init();
    _remainingToday = await _rateLimiter.remainingToday();

    // Load saved style preference
    final settingsBox = Hive.box('settings');
    final savedStyle =
        settingsBox.get('artStyle', defaultValue: 'indianMiniature') as String;
    _preferredStyle = ArtStyleExtension.fromName(savedStyle);
    _selectedStyle = _preferredStyle;

    // Don't load last wallpaper on fresh app open - start with empty state
    setState(() {});
  }

  /// Reload state from Hive when another screen modifies wallpaperHistory.
  void _syncFromHistory() {
    if (!mounted) return;
    final historyBox = Hive.box('wallpaperHistory');

    // If current record was deleted, clear the display
    if (_cleanImagePath != null) {
      bool found = false;
      for (final key in historyBox.keys) {
        try {
          final data = historyBox.get(key);
          if (data != null) {
            final record = WallpaperRecord.fromJson(
              Map<String, dynamic>.from(data as Map),
            );
            if (record.cleanImagePath == _cleanImagePath) {
              found = true;
              break;
            }
          }
        } catch (_) {}
      }
      if (!found) {
        // The displayed wallpaper was deleted — reload the last one
        _loadLastWallpaper();
        setState(() {});
      }
    }
  }

  /// Sync preferred art style when settings change
  void _syncPreferredStyle() {
    if (!mounted) return;
    final settingsBox = Hive.box('settings');
    final savedStyle =
        settingsBox.get('artStyle', defaultValue: 'indianMiniature') as String;
    final newPreferredStyle = ArtStyleExtension.fromName(savedStyle);

    if (newPreferredStyle != _preferredStyle) {
      setState(() {
        _preferredStyle = newPreferredStyle;
        _selectedStyle = newPreferredStyle;
        // Clear cached images for the new style
        _cleanImagePath = null;
        _overlayImagePath = null;
        _textInImagePath = null;
        _currentVerse = null;
      });
    }
  }

  void _loadLastWallpaper() {
    final historyBox = Hive.box('wallpaperHistory');
    if (historyBox.isNotEmpty) {
      // Find the most recent record by dateGenerated
      WallpaperRecord? latest;
      for (final key in historyBox.keys) {
        try {
          final data = historyBox.get(key);
          if (data != null) {
            final record = WallpaperRecord.fromJson(
              Map<String, dynamic>.from(data as Map),
            );
            if (latest == null ||
                record.dateGenerated.isAfter(latest.dateGenerated)) {
              latest = record;
            }
          }
        } catch (_) {}
      }
      if (latest != null) {
        _cleanImagePath = latest.cleanImagePath;
        _overlayImagePath = latest.verseImagePath;
        _textInImagePath = latest.textInImagePath.isNotEmpty
            ? latest.textInImagePath
            : null;

        // Load the full verse from cache if available
        final verseCache = Hive.box('verseCache');
        final cachedVerse = verseCache.get(latest.verseRef);
        if (cachedVerse != null) {
          _currentVerse = Verse.fromApiJson(
            Map<String, dynamic>.from(
              jsonDecode(jsonEncode(cachedVerse)) as Map,
            ),
          );
        }
      } else {
        _cleanImagePath = null;
        _overlayImagePath = null;
        _textInImagePath = null;
        _currentVerse = null;
      }
    } else {
      _cleanImagePath = null;
      _overlayImagePath = null;
      _textInImagePath = null;
      _currentVerse = null;
    }
  }

  Future<void> _generateWallpaper() async {
    if (_isGenerating) return;

    // Capture context-dependent values before any async gaps
    final view = View.of(context);
    final screenSize = view.physicalSize;
    final lang = context.locale.languageCode;

    // Block generation if no API key is configured
    if (!await ApiKeyService().hasGeminiApiKey()) {
      if (!mounted) return;
      _showApiKeyRequiredSnackBar();
      return;
    }

    if (!await _rateLimiter.canGenerate()) {
      if (!mounted) return;
      _showSnackBar('daily_limit_reached'.tr());
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final pixelWidth = screenSize.width.toInt();
      final pixelHeight = screenSize.height.toInt();
      final flutterSize = Size(screenSize.width, screenSize.height);

      // 1. Pick a random unused verse
      final pick = _verseTracker.pickRandomUnusedVerse();

      // Check if we just reset (all explored)
      if (_verseTracker.allExplored) {
        _showSnackBar('all_verses_explored'.tr());
      }

      // 2. Fetch verse from API
      final verse = await _gitaService.fetchVerse(pick.chapter, pick.verse);

      // Cache the verse for later display
      final verseCache = await Hive.openBox('verseCache');
      await verseCache.put(verse.key, verse.toJson());

      // Resolve display language
      String displayLang = 'english';
      if (lang == 'hi') displayLang = 'hindi';

      final settingsBox = Hive.box('settings');
      final preferredAuthor =
          settingsBox.get('preferredAuthor_$displayLang') as String?;
      final verseText = verse.getTranslation(
        language: displayLang,
        preferredAuthor: preferredAuthor,
      );

      // 3. Build clean image prompt (no text)
      final ratioLabel = _geminiService.bestAspectRatioLabel(flutterSize);
      final cleanPrompt = _promptService.buildPrompt(
        verse,
        _selectedStyle,
        aspectRatioLabel: ratioLabel,
        inImageText: false,
      );

      // 4. Fire insight generation + clean image in parallel.
      //    Insight uses the free text model (~1s), clean image takes ~10-15s.
      final insightFuture = _geminiService.generateInsight(
        verseText: verse.englishTranslation,
        sanskritText: verse.sanskrit,
        verseRef: verse.key,
        language: displayLang,
      );
      final cleanFuture = _geminiService.generateImage(
        cleanPrompt,
        screenSize: flutterSize,
      );

      // Wait for insight (fast) so we can build the text-in-image prompt
      String insightText;
      try {
        insightText = await insightFuture;
      } catch (_) {
        insightText = '';
      }
      final overlayText = insightText.isNotEmpty ? insightText : verseText;

      // Build text-in-image prompt using the insight one-liner
      final textInImagePrompt = _promptService.buildPrompt(
        verse,
        _selectedStyle,
        aspectRatioLabel: ratioLabel,
        inImageText: true,
        displayVerseText: overlayText,
        verseRef: verse.ref,
      );

      // Fire text-in-image generation (insight was fast, so minimal delay)
      final textInImgFuture = _geminiService.generateImage(
        textInImagePrompt,
        screenSize: flutterSize,
      );

      // Wait for both image results
      var cleanBytes = await cleanFuture;
      var textInImgBytes = await textInImgFuture;

      // 5. Resize both to exact screen resolution
      cleanBytes = await _compositorService.resizeToScreen(
        cleanBytes,
        pixelWidth,
        pixelHeight,
      );
      textInImgBytes = await _compositorService.resizeToScreen(
        textInImgBytes,
        pixelWidth,
        pixelHeight,
      );

      // 6. Save all three versions
      // Clean image
      final cleanPath = await _compositorService.saveCleanImage(
        imageBytes: cleanBytes,
        chapter: verse.chapter,
        verseNumber: verse.verseNumber,
        styleName: _selectedStyle.name,
      );

      // Manual text overlay on clean image (uses insight one-liner)
      final overlayPath = await _compositorService.saveVerseImage(
        imageBytes: cleanBytes,
        chapter: verse.chapter,
        verseNumber: verse.verseNumber,
        styleName: _selectedStyle.name,
        verseText: overlayText,
        verseRef: verse.ref,
        language: displayLang,
      );

      // AI text-in-image
      final textInImgPath = await _compositorService.saveTextInImage(
        imageBytes: textInImgBytes,
        chapter: verse.chapter,
        verseNumber: verse.verseNumber,
        styleName: _selectedStyle.name,
      );

      // 7. Save wallpaper record
      final record = WallpaperRecord(
        id: const Uuid().v4(),
        verseRef: verse.key,
        artStyle: _selectedStyle,
        geminiModel: _geminiService.activeModelId,
        dateGenerated: DateTime.now(),
        cleanImagePath: cleanPath,
        verseImagePath: overlayPath,
        textInImagePath: textInImgPath,
        chapter: verse.chapter,
        verseNumber: verse.verseNumber,
        verseText: verseText,
        sanskritText: verse.sanskrit,
        translationLanguage: displayLang,
        verseRendering: 'all',
        insightText: insightText,
      );

      final historyBox = Hive.box('wallpaperHistory');
      await historyBox.put(record.id, record.toJson());

      // 8. Mark verse as used and record generation
      await _verseTracker.markUsed(verse.chapter, verse.verseNumber);
      await _rateLimiter.recordGeneration();

      setState(() {
        _currentVerse = verse;
        _cleanImagePath = cleanPath;
        _overlayImagePath = overlayPath;
        _textInImagePath = textInImgPath;
        _remainingToday = _remainingToday - 1;
        _isGenerating = false;
      });

      // Cache this style's result for the session
      _styleCache[_selectedStyle] = _StyleCache(
        verse: verse,
        cleanImagePath: cleanPath,
        overlayImagePath: overlayPath,
        textInImagePath: textInImgPath,
      );

      // Update the home screen widget
      _widgetService.updateWidget(record);

      _showSnackBar('wallpaper_set_success'.tr(), isError: false);
    } catch (e) {
      setState(() => _isGenerating = false);
      _showSnackBar('generation_failed'.tr());
    }
  }

  Future<void> _setWallpaper(WallpaperTarget target) async {
    // Use whichever version is currently being previewed
    final path = _previewKey.currentState?.currentImagePath ?? _cleanImagePath;
    if (path == null) return;

    final success = await _wallpaperService.setWallpaper(
      filePath: path,
      target: target,
    );

    _showSnackBar(
      success ? 'wallpaper_set_success'.tr() : 'wallpaper_set_failed'.tr(),
      isError: !success,
    );
  }

  void _showApiKeyRequiredSnackBar() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('api_key_not_set_hint'.tr()),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'settings'.tr(),
          textColor: Colors.white,
          onPressed: () {
            // Navigate to settings tab (index 2) via the parent MainNavigation
            final navState = context.findAncestorStateOfType<NavigatorState>();
            navState?.context.findAncestorStateOfType<State>()?.setState(() {});
          },
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _onStyleChanged(ArtStyle style) {
    // Save current style's state into cache
    if (_cleanImagePath != null ||
        _overlayImagePath != null ||
        _textInImagePath != null) {
      _styleCache[_selectedStyle] = _StyleCache(
        verse: _currentVerse,
        cleanImagePath: _cleanImagePath,
        overlayImagePath: _overlayImagePath,
        textInImagePath: _textInImagePath,
      );
    }

    // Restore from cache if the new style was previously generated
    final cached = _styleCache[style];
    setState(() {
      _selectedStyle = style;
      _cleanImagePath = cached?.cleanImagePath;
      _overlayImagePath = cached?.overlayImagePath;
      _textInImagePath = cached?.textInImagePath;
      _currentVerse = cached?.verse;
    });
    // Don't persist to settings — the preferred/default style is only
    // changed from the Settings screen. Tapping a chip is a temporary
    // session selection that shouldn't reorder the chip list.
  }

  String _getDisplayLanguage() {
    final lang = context.locale.languageCode;
    if (lang == 'hi') return 'hindi';
    return 'english';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        children: [
          // App bar area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text(
                  'verse_of_the_day'.tr(),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_currentVerse != null)
                  Chip(
                    label: Text(
                      _currentVerse!.ref,
                      style: theme.textTheme.labelSmall,
                    ),
                    avatar: Icon(
                      Icons.auto_stories,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),

          // Style chips
          StyleChipRow(
            selectedStyle: _selectedStyle,
            onStyleChanged: _onStyleChanged,
            preferredStyle: _preferredStyle,
          ),

          // Wallpaper preview
          Expanded(
            flex: 5,
            child: WallpaperPreview(
              key: _previewKey,
              cleanImagePath: _cleanImagePath,
              overlayImagePath: _overlayImagePath,
              textInImagePath: _textInImagePath,
              isLoading: _isGenerating,
            ),
          ),
          const SizedBox(height: 12),

          // Verse card (if verse is loaded)
          if (_currentVerse != null)
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: VerseCard(
                  verse: _currentVerse!,
                  language: _getDisplayLanguage(),
                  preferredAuthor:
                      Hive.box(
                            'settings',
                          ).get('preferredAuthor_${_getDisplayLanguage()}')
                          as String?,
                ),
              ),
            ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: GenerationButton(
                    remainingToday: _remainingToday,
                    isGenerating: _isGenerating,
                    onPressed: _generateWallpaper,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  onPressed:
                      (_cleanImagePath != null ||
                          _overlayImagePath != null ||
                          _textInImagePath != null)
                      ? () async {
                          final target = await WallpaperTargetSheet.show(
                            context,
                          );
                          if (target != null) _setWallpaper(target);
                        }
                      : null,
                  icon: const Icon(Icons.wallpaper),
                  tooltip: 'set_wallpaper'.tr(),
                  style: IconButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StyleCache {
  final Verse? verse;
  final String? cleanImagePath;
  final String? overlayImagePath;
  final String? textInImagePath;

  const _StyleCache({
    this.verse,
    this.cleanImagePath,
    this.overlayImagePath,
    this.textInImagePath,
  });
}
