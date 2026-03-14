#!/usr/bin/env dart
// Generates style preview images for all active art styles.
//
// Picks a single iconic Bhagavad Gita shloka (Chapter 2, Verse 47 —
// "Karmanye vadhikaraste...") and generates a wallpaper-style image for each
// art style using the Gemini API, saving results to assets/style_previews/.
//
// Usage:
//   dart run scripts/generate_style_previews.dart GEMINI_API_KEY [MODEL_ID]
//
// Arguments:
//   GEMINI_API_KEY  — Your Gemini API key (required).
//   MODEL_ID        — Gemini model to use (optional, default: gemini-2.0-flash).
//
// Example:
//   dart run scripts/generate_style_previews.dart AIzaSy...
//   dart run scripts/generate_style_previews.dart AIzaSy... gemini-3.1-flash-image-preview

import 'dart:convert';
import 'dart:io';

// ---------------------------------------------------------------------------
// Art style definitions (mirrors lib/models/art_style.dart)
// ---------------------------------------------------------------------------

class StyleDef {
  final String name;
  final String filename;
  final String promptTemplate;

  const StyleDef({
    required this.name,
    required this.filename,
    required this.promptTemplate,
  });
}

const List<StyleDef> _styles = [
  StyleDef(
    name: 'Indian Miniature',
    filename: 'indian_miniature.png',
    promptTemplate:
        'A traditional Rajasthani miniature painting depicting the following spiritual concept: {verse}. '
        'Rich jewel-tone colors with gold leaf borders, intricate floral patterns in the margins, '
        'flat perspective with detailed figures in the Mughal miniature style. '
        'Ornate border decorations with peacocks and lotus motifs.',
  ),
  StyleDef(
    name: 'Ethereal Cosmic',
    filename: 'ethereal_cosmic.png',
    promptTemplate:
        'An ethereal cosmic scene depicting the following spiritual concept: {verse}. '
        'A glowing divine figure surrounded by swirling galaxies and nebulae, '
        'celestial light rays emanating outward, deep indigo and gold color palette, '
        'mystical atmosphere with floating lotus petals drifting through space, dreamlike luminous quality.',
  ),
  StyleDef(
    name: 'Watercolor',
    filename: 'watercolor.png',
    promptTemplate:
        'A soft watercolor painting depicting the following spiritual concept: {verse}. '
        'Gentle flowing brushstrokes with bleeding colors, serene and meditative mood, '
        'muted earth tones with touches of saffron and turquoise, '
        'white space around the edges, hand-painted artistic quality with visible paper texture.',
  ),
  StyleDef(
    name: 'Mandala',
    filename: 'mandala.png',
    promptTemplate:
        'An intricate mandala pattern inspired by the following spiritual concept: {verse}. '
        'Sacred geometry with concentric circles and lotus patterns, '
        'symmetrical design radiating from the center, gold and deep purple color scheme on a dark background, '
        'meditative and hypnotic quality, extremely high detail and precision.',
  ),
  StyleDef(
    name: 'Temple Stone Carving',
    filename: 'temple_stone_carving.png',
    promptTemplate:
        'A photorealistic rendering of the following spiritual concept depicted as an ancient Indian temple '
        'stone relief carving: {verse}. Intricate sculptural details reminiscent of Khajuraho or Ellora caves, '
        'warm sandstone texture with natural grain, dramatic side lighting creating deep shadows, '
        'archaeological art quality, sacred figures and symbols carved in high relief.',
  ),
];

// ---------------------------------------------------------------------------
// The shloka we use for all previews: BG 2.47 (arguably the most iconic verse)
// ---------------------------------------------------------------------------

const String _verseText =
    'You have a right to perform your prescribed duties, but you are not '
    'entitled to the fruits of your actions. Never consider yourself to be '
    'the cause of the results of your activities, nor be attached to inaction.';

const String _verseRef = '2.47';

// ---------------------------------------------------------------------------
// Gemini API helpers
// ---------------------------------------------------------------------------

const String _defaultModel = 'gemini-2.0-flash';
const Duration _timeout = Duration(seconds: 120);

String _buildPrompt(StyleDef style) {
  final stylePrompt = style.promptTemplate.replaceAll('{verse}', _verseText);

  const gitaContext =
      'This artwork is inspired by a shloka (verse) from the Bhagavad Gita, '
      'the ancient Hindu sacred scripture — a dialogue between Lord Krishna and '
      'warrior Arjuna on the battlefield of Kurukshetra. '
      'The imagery should reflect authentic Indian spiritual and philosophical themes.\n\n';

  const suffix =
      'Vertical composition, 9:16 aspect ratio, phone wallpaper format. '
      'No text, no watermark, no signature, no letters, no words. '
      'Serene spiritual atmosphere. '
      'Leave some breathing space at the bottom third for potential text overlay. '
      'High detail, rich textures.';

  return '$gitaContext$stylePrompt\n\n$suffix';
}

Future<List<int>> _generateImage(
  HttpClient client,
  String apiKey,
  String modelId,
  String prompt,
) async {
  final url = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/$modelId:generateContent?key=$apiKey',
  );

  final body = jsonEncode({
    'contents': [
      {
        'parts': [
          {'text': prompt},
        ],
      },
    ],
    'generationConfig': {
      'responseModalities': ['IMAGE'],
      'imageConfig': {'aspectRatio': '9:16'},
    },
  });

  final request = await client.postUrl(url);
  request.headers
    ..set(HttpHeaders.contentTypeHeader, 'application/json')
    ..set(HttpHeaders.acceptHeader, 'application/json');
  request.write(body);
  final response = await request.close();

  final responseBody = await response.transform(utf8.decoder).join();
  if (response.statusCode != 200) {
    throw Exception('Gemini API error ${response.statusCode}: $responseBody');
  }

  final json = jsonDecode(responseBody) as Map<String, dynamic>;
  final candidates = json['candidates'] as List<dynamic>;
  final content = candidates[0]['content'] as Map<String, dynamic>;
  final parts = content['parts'] as List<dynamic>;

  for (final part in parts) {
    final inlineData = part['inlineData'];
    if (inlineData != null) {
      final base64Data = inlineData['data'] as String;
      return base64Decode(base64Data);
    }
  }

  throw Exception('No image data found in Gemini response');
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

Future<void> main(List<String> args) async {
  // ---- Validate arguments ----
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run scripts/generate_style_previews.dart <GEMINI_API_KEY> [MODEL_ID]',
    );
    exit(1);
  }

  final apiKey = args[0];
  final modelId = args.length > 1 ? args[1] : _defaultModel;

  // ---- Ensure output directory exists ----
  final outDir = Directory('assets/style_previews');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  stdout.writeln('╔══════════════════════════════════════════════════╗');
  stdout.writeln('║       Sutra — Style Preview Generator           ║');
  stdout.writeln('╠══════════════════════════════════════════════════╣');
  stdout.writeln(
    '║  Verse : Bhagavad Gita $_verseRef'
    '${' ' * (30 - _verseRef.length)}║',
  );
  stdout.writeln(
    '║  Model : $modelId'
    '${' ' * (39 - modelId.length)}║',
  );
  stdout.writeln(
    '║  Styles: ${_styles.length}'
    '                                       ║',
  );
  stdout.writeln('╚══════════════════════════════════════════════════╝');
  stdout.writeln('');

  final client = HttpClient()..connectionTimeout = _timeout;
  var success = 0;
  var failed = 0;

  for (var i = 0; i < _styles.length; i++) {
    final style = _styles[i];
    final index = '${i + 1}/${_styles.length}';
    stdout.write('[$index] Generating ${style.name}... ');

    try {
      final prompt = _buildPrompt(style);
      final imageBytes = await _generateImage(client, apiKey, modelId, prompt);
      final file = File('${outDir.path}/${style.filename}');
      await file.writeAsBytes(imageBytes);
      stdout.writeln(
        '✅  (${(imageBytes.length / 1024).toStringAsFixed(0)} KB)',
      );
      success++;
    } catch (e) {
      stdout.writeln('❌');
      stderr.writeln('   Error: $e');
      failed++;
    }

    // Small delay between requests to be polite to the API
    if (i < _styles.length - 1) {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  client.close();

  stdout.writeln('');
  stdout.writeln('════════════════════════════════════════════════════');
  stdout.writeln(' Done!  $success succeeded, $failed failed.');
  stdout.writeln(' Output: ${outDir.path}/');
  stdout.writeln('════════════════════════════════════════════════════');

  exit(failed > 0 ? 1 : 0);
}
