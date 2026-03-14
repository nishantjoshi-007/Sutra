import 'dart:io';
import 'package:async_wallpaper/async_wallpaper.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:workmanager/workmanager.dart';

import 'package:sutra/models/art_style.dart';
import 'package:sutra/models/wallpaper_record.dart';
import 'package:sutra/services/api_key_service.dart';
import 'package:sutra/services/gemini_service.dart';
import 'package:sutra/services/gita_service.dart';
import 'package:sutra/services/prompt_service.dart';
import 'package:sutra/services/compositor_service.dart';
import 'package:sutra/services/rate_limiter.dart';
import 'package:sutra/services/verse_tracker.dart';

enum WallpaperTarget { home, lock, both }

extension WallpaperTargetExtension on WallpaperTarget {
  int get asyncWallpaperValue {
    switch (this) {
      case WallpaperTarget.home:
        return AsyncWallpaper.HOME_SCREEN;
      case WallpaperTarget.lock:
        return AsyncWallpaper.LOCK_SCREEN;
      case WallpaperTarget.both:
        return AsyncWallpaper.BOTH_SCREENS;
    }
  }

  String get displayKey {
    switch (this) {
      case WallpaperTarget.home:
        return 'home_screen';
      case WallpaperTarget.lock:
        return 'lock_screen';
      case WallpaperTarget.both:
        return 'both_screens';
    }
  }

  static WallpaperTarget fromName(String name) {
    return WallpaperTarget.values.firstWhere(
      (t) => t.name == name,
      orElse: () => WallpaperTarget.both,
    );
  }
}

class WallpaperService {
  static const String dailyTaskName = 'sutra_daily_wallpaper';

  /// Set a wallpaper from a local file path.
  Future<bool> setWallpaper({
    required String filePath,
    required WallpaperTarget target,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;

      final result = await AsyncWallpaper.setWallpaperFromFile(
        filePath: filePath,
        wallpaperLocation: target.asyncWallpaperValue,
        goToHome: false,
      );
      return result;
    } catch (e) {
      return false;
    }
  }

  /// Register the daily background wallpaper generation task.
  /// Targets approximately 6 AM local time.
  Future<void> scheduleDailyGeneration() async {
    await Workmanager().initialize(callbackDispatcher);

    // Calculate delay until next 6 AM
    final now = DateTime.now();
    var next6am = DateTime(now.year, now.month, now.day, 6, 0);
    if (now.isAfter(next6am)) {
      next6am = next6am.add(const Duration(days: 1));
    }
    final delayUntil6am = next6am.difference(now);

    await Workmanager().registerPeriodicTask(
      dailyTaskName,
      dailyTaskName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
      backoffPolicy: BackoffPolicy.exponential,
      initialDelay: delayUntil6am,
    );
  }

  /// Cancel the daily background task.
  Future<void> cancelDailyGeneration() async {
    await Workmanager().cancelByUniqueName(dailyTaskName);
  }
}

/// Top-level callback for Workmanager background execution.
/// This needs to be a top-level function (not inside a class).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName == WallpaperService.dailyTaskName) {
      try {
        // Initialize Flutter binding for rendering (Canvas, TextPainter, etc.)
        WidgetsFlutterBinding.ensureInitialized();

        // Initialize environment & storage in background isolate
        try {
          await dotenv.load(fileName: '.env');
        } catch (_) {
          // .env may not exist in open-source builds
        }
        await Hive.initFlutter();
        await Hive.openBox('settings');
        await Hive.openBox('wallpaperHistory');
        await Hive.openBox('verseCache');
        await Hive.openBox('insightCache');

        // Check API key — skip if not configured
        final apiKeyService = ApiKeyService();
        if (!await apiKeyService.hasGeminiApiKey()) return true;

        // Read user preferences
        final settingsBox = Hive.box('settings');
        final styleName =
            settingsBox.get('artStyle', defaultValue: 'indianMiniature')
                as String;
        final artStyle = ArtStyleExtension.fromName(styleName);
        final targetName =
            settingsBox.get('wallpaperTarget', defaultValue: 'both') as String;
        final wallpaperTarget = WallpaperTargetExtension.fromName(targetName);
        final langPref =
            settingsBox.get('appLanguage', defaultValue: 'en') as String;
        final displayLang = langPref == 'hi' ? 'hindi' : 'english';
        final preferredAuthor =
            settingsBox.get('preferredAuthor_$displayLang') as String?;

        // Initialize services
        final geminiService = GeminiService();
        await geminiService.init();
        final gitaService = GitaService();
        final promptService = PromptService();
        final compositorService = CompositorService();
        final rateLimiter = RateLimiter();
        final verseTracker = VerseTracker();
        await verseTracker.init();

        // Check daily limit
        if (!await rateLimiter.canGenerate()) return true;

        // 1. Pick unused verse
        final pick = verseTracker.pickRandomUnusedVerse();

        // 2. Fetch verse
        final verse = await gitaService.fetchVerse(pick.chapter, pick.verse);

        // Cache verse
        final verseCache = Hive.box('verseCache');
        await verseCache.put(verse.key, verse.toJson());

        final verseText = verse.getTranslation(
          language: displayLang,
          preferredAuthor: preferredAuthor,
        );

        // 3. Build clean prompt (use default phone aspect ratio)
        final ratioLabel = geminiService.bestAspectRatioLabel(null);
        final cleanPrompt = promptService.buildPrompt(
          verse,
          artStyle,
          aspectRatioLabel: ratioLabel,
          inImageText: false,
        );

        // 4. Generate insight + clean image in parallel
        final insightFuture = geminiService.generateInsight(
          verseText: verse.englishTranslation,
          sanskritText: verse.sanskrit,
          verseRef: verse.key,
          language: displayLang,
        );
        final cleanFuture = geminiService.generateImage(cleanPrompt);

        String insightText;
        try {
          insightText = await insightFuture;
        } catch (_) {
          insightText = '';
        }
        final overlayText = insightText.isNotEmpty ? insightText : verseText;

        // 5. Build text-in-image prompt
        final textInImagePrompt = promptService.buildPrompt(
          verse,
          artStyle,
          aspectRatioLabel: ratioLabel,
          inImageText: true,
          displayVerseText: overlayText,
          verseRef: verse.ref,
        );
        final textInImgFuture = geminiService.generateImage(textInImagePrompt);

        // Wait for images
        final cleanBytes = await cleanFuture;
        final textInImgBytes = await textInImgFuture;

        // 6. Save all three versions
        final cleanPath = await compositorService.saveCleanImage(
          imageBytes: cleanBytes,
          chapter: verse.chapter,
          verseNumber: verse.verseNumber,
          styleName: artStyle.name,
        );
        final overlayPath = await compositorService.saveVerseImage(
          imageBytes: cleanBytes,
          chapter: verse.chapter,
          verseNumber: verse.verseNumber,
          styleName: artStyle.name,
          verseText: overlayText,
          verseRef: verse.ref,
          language: displayLang,
        );
        final textInImgPath = await compositorService.saveTextInImage(
          imageBytes: textInImgBytes,
          chapter: verse.chapter,
          verseNumber: verse.verseNumber,
          styleName: artStyle.name,
        );

        // 7. Save record
        final record = WallpaperRecord(
          id: const Uuid().v4(),
          verseRef: verse.key,
          artStyle: artStyle,
          geminiModel: geminiService.activeModelId,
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

        // 8. Mark used & record generation
        await verseTracker.markUsed(verse.chapter, verse.verseNumber);
        await rateLimiter.recordGeneration();

        // 9. Set as wallpaper
        final wallpaperService = WallpaperService();
        await wallpaperService.setWallpaper(
          filePath: overlayPath,
          target: wallpaperTarget,
        );

        // 10. Update home screen widget with latest data
        await _updateWidgetData(record);

        return true;
      } catch (e) {
        return false;
      }
    }
    return false;
  });
}

/// Update home screen widget data from background task.
Future<void> _updateWidgetData(WallpaperRecord record) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'widget_verse_ref',
      '${record.chapter}.${record.verseNumber}',
    );
    await prefs.setString('widget_shloka', record.sanskritText);
    await prefs.setString('widget_translation', record.verseText);
    await prefs.setString('widget_one_liner', record.insightText);
    await prefs.setString('widget_clean_image', record.cleanImagePath);
    await prefs.setString('widget_overlay_image', record.verseImagePath);
    await prefs.setString('widget_text_in_image', record.textInImagePath);
    await prefs.setString('widget_language', record.translationLanguage);
    await prefs.setString('widget_art_style', record.artStyle.name);
  } catch (_) {}
}
