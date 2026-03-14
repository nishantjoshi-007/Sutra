import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class CompositorService {
  /// Save the clean version (raw Gemini image) to local storage.
  Future<String> saveCleanImage({
    required Uint8List imageBytes,
    required int chapter,
    required int verseNumber,
    required String styleName,
  }) async {
    final dir = await _wallpaperDir();
    final date = DateTime.now().toIso8601String().split('T')[0];
    final filename = 'clean_${chapter}_${verseNumber}_${styleName}_$date.png';
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(imageBytes);
    return file.path;
  }

  /// Save the AI-generated text-in-image version to local storage.
  Future<String> saveTextInImage({
    required Uint8List imageBytes,
    required int chapter,
    required int verseNumber,
    required String styleName,
  }) async {
    final dir = await _wallpaperDir();
    final date = DateTime.now().toIso8601String().split('T')[0];
    final filename =
        'textinimg_${chapter}_${verseNumber}_${styleName}_$date.png';
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(imageBytes);
    return file.path;
  }

  /// Composite verse text onto the image and save.
  Future<String> saveVerseImage({
    required Uint8List imageBytes,
    required int chapter,
    required int verseNumber,
    required String styleName,
    required String verseText,
    required String verseRef,
    required String language,
  }) async {
    // Decode the image
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final width = image.width;
    final height = image.height;

    // Create a picture recorder and canvas
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Draw the background image
    canvas.drawImage(image, Offset.zero, Paint());

    // Draw gradient overlay at bottom 35%
    final gradientRect = Rect.fromLTWH(
      0,
      height * 0.65,
      width.toDouble(),
      height * 0.35,
    );
    final gradientPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Color(0xBB000000)],
      ).createShader(gradientRect);
    canvas.drawRect(gradientRect, gradientPaint);

    // Determine font family based on language
    final fontFamily = (language == 'hindi' || language == 'sanskrit')
        ? 'NotoSerifDevanagari'
        : 'Merriweather';

    // Draw verse reference (e.g., "Bhagavad Gita 2.47")
    final refPainter = TextPainter(
      text: TextSpan(
        text: '— Bhagavad Gita $verseRef',
        style: TextStyle(
          color: Colors.white70,
          fontSize: (width * 0.025).clamp(14.0, 28.0),
          fontFamily: fontFamily,
          fontStyle: FontStyle.italic,
          shadows: const [
            Shadow(blurRadius: 8, color: Colors.black),
            Shadow(blurRadius: 16, color: Colors.black54),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width - 80);

    // Draw verse text
    final versePainter = TextPainter(
      text: TextSpan(
        text: verseText,
        style: TextStyle(
          color: Colors.white,
          fontSize: (width * 0.032).clamp(16.0, 36.0),
          fontFamily: fontFamily,
          height: 1.5,
          shadows: const [
            Shadow(blurRadius: 8, color: Colors.black),
            Shadow(blurRadius: 16, color: Colors.black54),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 6,
      ellipsis: '...',
    )..layout(maxWidth: width - 80);

    const padding = 40.0;
    final bottomY = height - padding - refPainter.height;
    final verseY = bottomY - versePainter.height - 12;

    versePainter.paint(canvas, Offset(padding, verseY));
    refPainter.paint(canvas, Offset(padding, bottomY));

    // Export to image
    final picture = recorder.endRecording();
    final composited = await picture.toImage(width, height);
    final byteData = await composited.toByteData(
      format: ui.ImageByteFormat.png,
    );

    if (byteData == null) {
      throw Exception('Failed to composite wallpaper image');
    }

    // Save to file
    final dir = await _wallpaperDir();
    final date = DateTime.now().toIso8601String().split('T')[0];
    final filename = 'verse_${chapter}_${verseNumber}_${styleName}_$date.png';
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file.path;
  }

  /// Resize image bytes to exactly match the device screen resolution.
  /// This ensures the wallpaper fits pixel-perfectly without scaling.
  Future<Uint8List> resizeToScreen(
    Uint8List imageBytes,
    int targetWidth,
    int targetHeight,
  ) async {
    final codec = await ui.instantiateImageCodec(
      imageBytes,
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );
    final frame = await codec.getNextFrame();
    final resized = frame.image;

    final byteData = await resized.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw Exception('Failed to resize image');
    }
    return byteData.buffer.asUint8List();
  }

  /// Get (and create if needed) the wallpapers directory.
  Future<Directory> _wallpaperDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final wallpaperDir = Directory('${appDir.path}/wallpapers');
    if (!await wallpaperDir.exists()) {
      await wallpaperDir.create(recursive: true);
    }
    return wallpaperDir;
  }

  /// Calculate total storage used by wallpapers in MB.
  Future<double> getStorageUsedMB() async {
    final dir = await _wallpaperDir();
    if (!await dir.exists()) return 0.0;

    int totalBytes = 0;
    await for (final entity in dir.list()) {
      if (entity is File) {
        totalBytes += await entity.length();
      }
    }
    return totalBytes / (1024 * 1024);
  }

  /// Delete a wallpaper's files (clean, overlay, and text-in-image).
  Future<void> deleteWallpaper(
    String cleanPath,
    String versePath, [
    String? textInImagePath,
  ]) async {
    final cleanFile = File(cleanPath);
    final verseFile = File(versePath);
    if (await cleanFile.exists()) await cleanFile.delete();
    // Avoid double-delete if verse path equals clean path
    if (versePath != cleanPath && await verseFile.exists()) {
      await verseFile.delete();
    }
    if (textInImagePath != null && textInImagePath.isNotEmpty) {
      final textInImageFile = File(textInImagePath);
      if (textInImagePath != cleanPath &&
          textInImagePath != versePath &&
          await textInImageFile.exists()) {
        await textInImageFile.delete();
      }
    }
  }
}
