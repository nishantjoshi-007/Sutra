import 'dart:io';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sutra/models/wallpaper_record.dart';
import 'package:sutra/models/widget_style.dart';
import 'package:sutra/widgets/sutra_home_widget.dart';

class WidgetService {
  static const String _androidWidgetName = 'GitaWidgetProvider';

  /// Get the user-selected widget style from settings.
  WidgetStyle getSelectedStyle() {
    final box = Hive.box('settings');
    final name =
        box.get('widgetStyle', defaultValue: 'imageOneLiner') as String;
    return WidgetStyleExtension.fromName(name);
  }

  /// Save the selected widget style.
  Future<void> setSelectedStyle(WidgetStyle style) async {
    final box = Hive.box('settings');
    await box.put('widgetStyle', style.name);
  }

  /// Update the home screen widget with the latest wallpaper data.
  /// Call this after every wallpaper generation.
  Future<void> updateWidget(WallpaperRecord record) async {
    try {
      // Save data to SharedPreferences for native widget access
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

      final style = getSelectedStyle();

      // Render the Flutter widget to an image for the native widget
      await _renderWidgetImage(record, style);

      // Notify the native widget to refresh
      await HomeWidget.updateWidget(androidName: _androidWidgetName);
    } catch (_) {}
  }

  /// Re-render the widget with the current data and a new style.
  /// Used when user changes widget style in settings.
  Future<void> refreshWithStyle(WidgetStyle style) async {
    try {
      final record = _getLatestRecord();
      if (record == null) return;

      await _renderWidgetImage(record, style);
      await HomeWidget.updateWidget(androidName: _androidWidgetName);
    } catch (_) {}
  }

  /// Render the appropriate Flutter widget layout as a screenshot.
  Future<void> _renderWidgetImage(
    WallpaperRecord record,
    WidgetStyle style,
  ) async {
    // Check that image files exist for image-based styles
    String? imagePath;
    if (style.hasImage) {
      final cleanFile = File(record.cleanImagePath);
      if (await cleanFile.exists()) {
        imagePath = record.cleanImagePath;
      }
    }

    final widget = SutraHomeWidget(
      style: style,
      imagePath: imagePath,
      shloka: record.sanskritText,
      translation: record.verseText,
      oneLiner: record.insightText,
      verseRef: '${record.chapter}.${record.verseNumber}',
      language: record.translationLanguage,
    );

    await HomeWidget.renderFlutterWidget(
      widget,
      key: 'widget_rendered_image',
      logicalSize: const Size(400, 400),
    );
  }

  /// Get the most recent wallpaper record from history.
  WallpaperRecord? _getLatestRecord() {
    final historyBox = Hive.box('wallpaperHistory');
    if (historyBox.isEmpty) return null;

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
    return latest;
  }
}
