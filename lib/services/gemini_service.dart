import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:sutra/config/gemini_config.dart';
import 'package:sutra/services/api_key_service.dart';

class GeminiService {
  late final Dio _dio;
  late final Box<dynamic> _settingsBox;
  final ApiKeyService _apiKeyService = ApiKeyService();

  GeminiService() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
  }

  Future<void> init() async {
    _settingsBox = await Hive.openBox('settings');
  }

  /// Get the currently active model ID.
  String get activeModelId =>
      _settingsBox.get('geminiModel', defaultValue: GeminiConfig.defaultModelId)
          as String;

  /// Set the active model.
  Future<void> setActiveModel(String modelId) async {
    await _settingsBox.put('geminiModel', modelId);
  }

  /// Get the active model config.
  GeminiModel get activeModel => GeminiConfig.getModel(activeModelId);

  /// Generate an image from a text prompt.
  /// Returns the raw image bytes (PNG/JPEG).
  /// [screenSize] is used to pick the closest supported Gemini aspect ratio.
  Future<Uint8List> generateImage(String prompt, {Size? screenSize}) async {
    final apiKey = await _apiKeyService.getGeminiApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw GeminiException(
        'Gemini API key not configured. Add it in Settings.',
      );
    }
    final modelId = activeModelId;
    final url = '${_geminiBaseUrl(modelId)}:generateContent?key=$apiKey';

    final aspectRatio = _bestAspectRatio(screenSize);

    final body = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'responseModalities': ['IMAGE'],
        'imageConfig': {'aspectRatio': aspectRatio},
      },
    };

    try {
      final response = await _dio.post(url, data: body);
      return _extractImageBytes(response.data);
    } on DioException catch (e) {
      // Retry once on failure
      try {
        final response = await _dio.post(url, data: body);
        return _extractImageBytes(response.data);
      } on DioException {
        throw GeminiException(
          'Image generation failed after retry: ${e.message}',
          statusCode: e.response?.statusCode,
        );
      }
    }
  }

  /// Generate a motivational one-liner insight from a Bhagavad Gita verse.
  /// Uses the free gemini-2.0-flash model to keep costs zero.
  /// Results are cached per verse+language in Hive 'insightCache' box.
  Future<String> generateInsight({
    required String verseText,
    required String sanskritText,
    required String verseRef,
    required String language,
  }) async {
    // Check cache first
    final cacheBox = Hive.box('insightCache');
    final cacheKey = '${verseRef}_$language';
    final cached = cacheBox.get(cacheKey) as String?;
    if (cached != null && cached.isNotEmpty) return cached;

    final apiKey = await _apiKeyService.getGeminiApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) return '';
    const modelId = 'gemini-2.0-flash'; // Free model for text
    final url = '${_geminiBaseUrl(modelId)}:generateContent?key=$apiKey';

    final langInstruction = language == 'hindi'
        ? 'Respond in Hindi (Devanagari script).'
        : 'Respond in English.';

    final prompt =
        'You are a spiritual wisdom distiller. Given a Bhagavad Gita verse, '
        'extract the single most powerful motivational or life-wisdom takeaway '
        'and express it as one short, impactful sentence (max 12 words) that '
        'someone would want on their phone wallpaper.\n\n'
        'Rules:\n'
        '- No religious jargon. No quotation marks. No verse references.\n'
        '- Make it universally relatable — about life, courage, peace, purpose, or inner strength.\n'
        '- It should feel like a deep, personal realization — not a translation.\n'
        '- $langInstruction\n\n'
        'Sanskrit: $sanskritText\n\n'
        'Translation: $verseText\n\n'
        'One-liner:';

    final body = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {'temperature': 0.9, 'maxOutputTokens': 60},
    };

    try {
      final response = await _dio.post(url, data: body);
      final candidates = response.data['candidates'] as List<dynamic>;
      final content = candidates[0]['content'] as Map<String, dynamic>;
      final parts = content['parts'] as List<dynamic>;
      final text = (parts[0]['text'] as String).trim();

      // Clean up: strip wrapping quotes and trailing period
      var cleaned = text.trim();
      if (cleaned.startsWith('"') ||
          cleaned.startsWith("'") ||
          cleaned.startsWith('\u201C') ||
          cleaned.startsWith('\u2018')) {
        cleaned = cleaned.substring(1);
      }
      if (cleaned.endsWith('"') ||
          cleaned.endsWith("'") ||
          cleaned.endsWith('\u201D') ||
          cleaned.endsWith('\u2019')) {
        cleaned = cleaned.substring(0, cleaned.length - 1);
      }
      if (cleaned.endsWith('.')) {
        cleaned = cleaned.substring(0, cleaned.length - 1);
      }
      cleaned = cleaned.trim();

      // Cache the result
      await cacheBox.put(cacheKey, cleaned);
      return cleaned;
    } catch (e) {
      // Return empty on failure — caller will use fallback
      return '';
    }
  }

  /// Pick the closest Gemini-supported aspect ratio label for the device.
  String bestAspectRatioLabel(Size? screenSize) {
    return _bestAspectRatio(screenSize);
  }

  /// Pick the closest Gemini-supported aspect ratio for the device screen.
  /// Supported: 1:1, 3:4, 4:3, 9:16, 16:9
  String _bestAspectRatio(Size? screenSize) {
    if (screenSize == null) return '9:16';

    final deviceRatio = screenSize.width / screenSize.height;

    const supported = {
      '9:16': 9 / 16, // 0.5625 — tall phone (most common)
      '3:4': 3 / 4, // 0.75 — tablet-ish
      '1:1': 1.0, // square
      '4:3': 4 / 3, // landscape
      '16:9': 16 / 9, // wide landscape
    };

    String best = '9:16';
    double bestDiff = double.infinity;
    for (final entry in supported.entries) {
      final diff = (deviceRatio - entry.value).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = entry.key;
      }
    }
    return best;
  }

  String _geminiBaseUrl(String modelId) =>
      'https://generativelanguage.googleapis.com/v1beta/models/$modelId';

  Uint8List _extractImageBytes(dynamic responseData) {
    try {
      final candidates = responseData['candidates'] as List<dynamic>;
      final content = candidates[0]['content'] as Map<String, dynamic>;
      final parts = content['parts'] as List<dynamic>;

      for (final part in parts) {
        if (part['inlineData'] != null) {
          final base64Data = part['inlineData']['data'] as String;
          return base64Decode(base64Data);
        }
      }

      throw GeminiException('No image data found in Gemini response');
    } catch (e) {
      if (e is GeminiException) rethrow;
      throw GeminiException('Failed to parse Gemini response: $e');
    }
  }
}

class GeminiException implements Exception {
  final String message;
  final int? statusCode;

  GeminiException(this.message, {this.statusCode});

  @override
  String toString() => 'GeminiException($statusCode): $message';
}
