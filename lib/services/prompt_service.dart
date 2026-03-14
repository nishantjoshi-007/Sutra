import 'package:sutra/models/art_style.dart';
import 'package:sutra/models/verse.dart';

class PromptService {
  /// Build a full Gemini prompt from a verse and art style.
  /// [inImageText] if true, instructs Gemini to render verse text in the image.
  String buildPrompt(
    Verse verse,
    ArtStyle style, {
    String aspectRatioLabel = '9:16',
    bool inImageText = false,
    String? displayVerseText,
    String? verseRef,
  }) {
    final verseText = verse.englishTranslation;
    final stylePrompt = style.promptTemplate.replaceAll('{verse}', verseText);

    // Context preamble so Gemini knows the spiritual source
    const gitaContext =
        'This artwork is inspired by a shloka (verse) from the Bhagavad Gita, '
        'the ancient Hindu sacred scripture — a dialogue between Lord Krishna and '
        'warrior Arjuna on the battlefield of Kurukshetra. '
        'The imagery should reflect authentic Indian spiritual and philosophical themes.\n\n';

    if (inImageText && displayVerseText != null) {
      final suffix =
          'Vertical composition, $aspectRatioLabel aspect ratio, phone wallpaper format. '
          'Beautifully integrate this sacred verse text into the artwork, rendered in an elegant, '
          'legible font that harmonizes with the art style:\n'
          '"$displayVerseText"\n'
          '— Bhagavad Gita ${verseRef ?? ""}\n'
          'The text should feel like a natural part of the composition. '
          'No watermark, no signature. '
          'Serene spiritual atmosphere. High detail, rich textures.';
      return '$gitaContext$stylePrompt\n\n$suffix';
    }

    final suffix =
        'Vertical composition, $aspectRatioLabel aspect ratio, phone wallpaper format. '
        'No text, no watermark, no signature, no letters, no words. '
        'Serene spiritual atmosphere. '
        'Leave some breathing space at the bottom third for potential text overlay. '
        'High detail, rich textures.';

    return '$gitaContext$stylePrompt\n\n$suffix';
  }
}
