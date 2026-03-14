import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sutra/models/widget_style.dart';

/// Flutter widget that gets rendered as a screenshot for the Android home widget.
/// Each [WidgetStyle] produces a different layout.
class SutraHomeWidget extends StatelessWidget {
  final WidgetStyle style;
  final String? imagePath;
  final String shloka;
  final String translation;
  final String oneLiner;
  final String verseRef;
  final String language;

  const SutraHomeWidget({
    super.key,
    required this.style,
    this.imagePath,
    this.shloka = '',
    this.translation = '',
    this.oneLiner = '',
    this.verseRef = '',
    this.language = 'english',
  });

  bool get _isDevanagari => language == 'hindi' || language == 'sanskrit';
  String get _bodyFont =>
      _isDevanagari ? 'NotoSerifDevanagari' : 'Merriweather';
  String get _sansFont => 'NotoSerifDevanagari';

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case WidgetStyle.imageOneLiner:
        return _buildImageWithText(oneLiner);
      case WidgetStyle.imageShloka:
        return _buildImageWithText(shloka, isSanskrit: true);
      case WidgetStyle.imageTranslation:
        return _buildImageWithText(translation);
      case WidgetStyle.imageOnly:
        return _buildImageOnly();
      case WidgetStyle.oneLinerOnly:
        return _buildTextCard(
          body: oneLiner,
          footer: 'Bhagavad Gita $verseRef',
        );
      case WidgetStyle.shlokaOnly:
        return _buildTextCard(
          body: shloka,
          isSanskrit: true,
          footer: 'Bhagavad Gita $verseRef',
        );
      case WidgetStyle.shlokaTranslation:
        return _buildShlokaTranslation();
      case WidgetStyle.verseOfTheDay:
        return _buildVerseOfTheDay();
    }
  }

  // ---------------------------------------------------------------------------
  // Image-based layouts
  // ---------------------------------------------------------------------------

  Widget _buildImageOnly() {
    return SizedBox(
      width: 400,
      height: 400,
      child: _imageBackground(child: const SizedBox.shrink()),
    );
  }

  Widget _buildImageWithText(String text, {bool isSanskrit = false}) {
    final displayText = text.isNotEmpty
        ? text
        : (isSanskrit ? shloka : oneLiner);
    if (displayText.isEmpty) return _buildImageOnly();

    return SizedBox(
      width: 400,
      height: 400,
      child: _imageBackground(
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC000000)],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayText,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isSanskrit ? 15 : 17,
                    fontFamily: isSanskrit ? _sansFont : _bodyFont,
                    height: 1.5,
                    shadows: const [Shadow(blurRadius: 6, color: Colors.black)],
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  '— Bhagavad Gita $verseRef',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageBackground({required Widget child}) {
    if (imagePath != null && File(imagePath!).existsSync()) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: DecorationImage(
            image: FileImage(File(imagePath!)),
            fit: BoxFit.cover,
          ),
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(20), child: child),
      );
    }
    // Fallback: gradient background
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A0A2E), Color(0xFF4A1942), Color(0xFFFF9933)],
        ),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(20), child: child),
    );
  }

  // ---------------------------------------------------------------------------
  // Text-only card layouts
  // ---------------------------------------------------------------------------

  Widget _buildTextCard({
    required String body,
    bool isSanskrit = false,
    String footer = '',
  }) {
    final displayBody = body.isNotEmpty ? body : '...';
    return SizedBox(
      width: 400,
      height: 400,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8F0), Color(0xFFFFF0E0)],
          ),
          border: Border.all(color: const Color(0xFFFF9933), width: 1.5),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Decorative Om symbol
            const Text(
              '\u0950',
              style: TextStyle(
                fontSize: 28,
                color: Color(0xFFFF9933),
                fontFamily: 'NotoSerifDevanagari',
              ),
            ),
            const SizedBox(height: 12),
            // Decorative line
            Container(width: 60, height: 1.5, color: const Color(0xFFFF9933)),
            const SizedBox(height: 16),
            // Body text
            Text(
              displayBody,
              style: TextStyle(
                color: const Color(0xFF2D1810),
                fontSize: isSanskrit ? 16 : 18,
                fontFamily: isSanskrit ? _sansFont : _bodyFont,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            Container(width: 60, height: 1.5, color: const Color(0xFFFF9933)),
            const SizedBox(height: 10),
            if (footer.isNotEmpty)
              Text(
                footer,
                style: const TextStyle(
                  color: Color(0xFF8B6914),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildShlokaTranslation() {
    return SizedBox(
      width: 400,
      height: 400,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8F0), Color(0xFFFFF0E0)],
          ),
          border: Border.all(color: const Color(0xFFFF9933), width: 1.5),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Verse reference
            Text(
              'Bhagavad Gita $verseRef',
              style: const TextStyle(
                color: Color(0xFFFF9933),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            // Sanskrit shloka
            if (shloka.isNotEmpty)
              Text(
                shloka,
                style: TextStyle(
                  color: const Color(0xFF2D1810),
                  fontSize: 14,
                  fontFamily: _sansFont,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 10),
            Container(width: 40, height: 1, color: const Color(0xFFFF9933)),
            const SizedBox(height: 10),
            // Translation
            if (translation.isNotEmpty)
              Text(
                translation,
                style: TextStyle(
                  color: const Color(0xFF5C3D2E),
                  fontSize: 13,
                  fontFamily: _bodyFont,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerseOfTheDay() {
    return SizedBox(
      width: 400,
      height: 400,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0A2E), Color(0xFF2D1042)],
          ),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                const Text(
                  '\u0950',
                  style: TextStyle(
                    fontSize: 22,
                    color: Color(0xFFFF9933),
                    fontFamily: 'NotoSerifDevanagari',
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'VERSE OF THE DAY',
                      style: TextStyle(
                        color: Color(0xFFFF9933),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      'Bhagavad Gita $verseRef',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              height: 0.5,
              color: Colors.white24,
            ),
            const SizedBox(height: 14),
            // Sanskrit
            if (shloka.isNotEmpty)
              Text(
                shloka,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontFamily: _sansFont,
                  height: 1.4,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            if (shloka.isNotEmpty) const SizedBox(height: 10),
            // Translation
            if (translation.isNotEmpty)
              Text(
                translation,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontFamily: _bodyFont,
                  height: 1.5,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            if (translation.isNotEmpty) const SizedBox(height: 10),
            // One-liner highlight
            if (oneLiner.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x33FF9933),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  oneLiner,
                  style: const TextStyle(
                    color: Color(0xFFFFBB66),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
