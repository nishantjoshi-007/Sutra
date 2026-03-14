import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sutra/config/api_constants.dart';
import 'package:sutra/models/verse.dart';

class GitaService {
  late final Dio _dio;

  GitaService() {
    final apiKey = dotenv.env['GITA_RAPIDAPI_KEY'] ?? '';
    final apiHost =
        dotenv.env['GITA_RAPIDAPI_HOST'] ?? 'bhagavad-gita3.p.rapidapi.com';

    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.gitaBaseUrl,
        headers: {
          if (apiKey.isNotEmpty) 'X-RapidAPI-Key': apiKey,
          'X-RapidAPI-Host': apiHost,
        },
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
  }

  /// Fetch a specific verse with full translations and commentaries.
  Future<Verse> fetchVerse(int chapter, int verseNumber) async {
    try {
      final response = await _dio.get(
        '/chapters/$chapter/verses/$verseNumber/',
      );
      return Verse.fromApiJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw GitaApiException(
        'Failed to fetch verse $chapter.$verseNumber: ${e.message}',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Fetch all verses in a chapter.
  Future<List<Verse>> fetchChapterVerses(int chapter) async {
    try {
      final response = await _dio.get('/chapters/$chapter/verses/');
      final list = response.data as List<dynamic>;
      return list
          .map((v) => Verse.fromApiJson(v as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw GitaApiException(
        'Failed to fetch chapter $chapter verses: ${e.message}',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Fetch chapter metadata (name, verse count, summary).
  Future<Map<String, dynamic>> fetchChapter(int chapter) async {
    try {
      final response = await _dio.get('/chapters/$chapter/');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw GitaApiException(
        'Failed to fetch chapter $chapter: ${e.message}',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Fetch all 18 chapters metadata.
  Future<List<Map<String, dynamic>>> fetchAllChapters() async {
    try {
      final response = await _dio.get('/chapters/?skip=0&limit=18');
      final list = response.data as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw GitaApiException(
        'Failed to fetch chapters: ${e.message}',
        statusCode: e.response?.statusCode,
      );
    }
  }
}

class GitaApiException implements Exception {
  final String message;
  final int? statusCode;

  GitaApiException(this.message, {this.statusCode});

  @override
  String toString() => 'GitaApiException($statusCode): $message';
}
