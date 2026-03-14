import 'package:sutra/models/art_style.dart';

class WallpaperRecord {
  final String id;
  final String verseRef; // e.g. "2_47"
  final ArtStyle artStyle;
  final String geminiModel;
  final DateTime dateGenerated;
  final String cleanImagePath;
  final String verseImagePath;
  final String textInImagePath; // AI-generated text baked into image
  final int chapter;
  final int verseNumber;
  final String verseText; // The translation used for overlay
  final String sanskritText; // Original Sanskrit shloka
  final String translationLanguage; // 'english' or 'hindi'
  final String verseRendering; // 'overlay' or 'inImage' (legacy)
  final String insightText; // Motivational one-liner for overlay

  const WallpaperRecord({
    required this.id,
    required this.verseRef,
    required this.artStyle,
    required this.geminiModel,
    required this.dateGenerated,
    required this.cleanImagePath,
    required this.verseImagePath,
    this.textInImagePath = '',
    required this.chapter,
    required this.verseNumber,
    required this.verseText,
    this.sanskritText = '',
    this.translationLanguage = 'english',
    this.verseRendering = 'overlay',
    this.insightText = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'verseRef': verseRef,
    'artStyle': artStyle.name,
    'geminiModel': geminiModel,
    'dateGenerated': dateGenerated.toIso8601String(),
    'cleanImagePath': cleanImagePath,
    'verseImagePath': verseImagePath,
    'textInImagePath': textInImagePath,
    'chapter': chapter,
    'verseNumber': verseNumber,
    'verseText': verseText,
    'sanskritText': sanskritText,
    'translationLanguage': translationLanguage,
    'verseRendering': verseRendering,
    'insightText': insightText,
  };

  factory WallpaperRecord.fromJson(Map<String, dynamic> json) {
    return WallpaperRecord(
      id: json['id'] as String,
      verseRef: json['verseRef'] as String,
      artStyle: ArtStyleExtension.fromName(json['artStyle'] as String),
      geminiModel: json['geminiModel'] as String,
      dateGenerated: DateTime.parse(json['dateGenerated'] as String),
      cleanImagePath: json['cleanImagePath'] as String,
      verseImagePath: json['verseImagePath'] as String,
      textInImagePath: (json['textInImagePath'] as String?) ?? '',
      chapter: json['chapter'] as int,
      verseNumber: json['verseNumber'] as int,
      verseText: json['verseText'] as String,
      sanskritText: (json['sanskritText'] as String?) ?? '',
      translationLanguage:
          (json['translationLanguage'] as String?) ?? 'english',
      verseRendering: (json['verseRendering'] as String?) ?? 'overlay',
      insightText: (json['insightText'] as String?) ?? '',
    );
  }
}
