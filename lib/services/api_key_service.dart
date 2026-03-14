import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiKeyService {
  static const _geminiKeyName = 'gemini_api_key';
  static final ApiKeyService _instance = ApiKeyService._();
  factory ApiKeyService() => _instance;
  ApiKeyService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String? _cachedKey;

  /// Read the Gemini API key from secure storage (cached after first read).
  Future<String?> getGeminiApiKey() async {
    _cachedKey ??= await _storage.read(key: _geminiKeyName);
    return _cachedKey;
  }

  /// Save a new Gemini API key to secure storage.
  Future<void> setGeminiApiKey(String key) async {
    await _storage.write(key: _geminiKeyName, value: key);
    _cachedKey = key;
  }

  /// Check whether a Gemini API key has been configured.
  Future<bool> hasGeminiApiKey() async {
    final key = await getGeminiApiKey();
    return key != null && key.trim().isNotEmpty;
  }

  /// Delete the stored key.
  Future<void> deleteGeminiApiKey() async {
    await _storage.delete(key: _geminiKeyName);
    _cachedKey = null;
  }

  /// Validate a Gemini API key by making a cheap text-only call to the free
  /// gemini-2.0-flash model. Returns `null` on success or a user-friendly
  /// error message on failure.
  static Future<String?> validateApiKey(String apiKey) async {
    const model = 'gemini-2.0-flash';
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    try {
      final response = await dio.post(
        url,
        data: {
          'contents': [
            {
              'parts': [
                {'text': 'Say OK'},
              ],
            },
          ],
          'generationConfig': {'maxOutputTokens': 3},
        },
      );

      final data = response.data;
      if (data is Map<String, dynamic> &&
          data['candidates'] is List &&
          (data['candidates'] as List).isNotEmpty) {
        return null; // Success
      }
      return 'Unexpected response from Gemini. Please check your API key.';
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400) {
        // Try to extract the actual error message from the response
        final data = e.response?.data;
        if (data is Map<String, dynamic>) {
          final error = data['error'];
          if (error is Map<String, dynamic>) {
            final message = error['message'] as String?;
            if (message != null) return message;
          }
        }
        return 'Invalid API key. Please check and try again.';
      }
      if (status == 403) {
        return 'API key does not have permission. Enable the Generative Language API in Google Cloud Console.';
      }
      if (status == 429) {
        return 'Rate limited — the key works but you\'ve hit the quota. Try again later.';
      }
      return 'Connection error (HTTP $status). Please check your network and try again.';
    } catch (e) {
      return 'Could not reach Gemini. Check your internet connection.';
    } finally {
      dio.close();
    }
  }
}
