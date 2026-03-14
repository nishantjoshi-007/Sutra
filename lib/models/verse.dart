class Translation {
  final int id;
  final String description;
  final String authorName;
  final String language;

  const Translation({
    required this.id,
    required this.description,
    required this.authorName,
    required this.language,
  });

  factory Translation.fromJson(Map<String, dynamic> json) {
    return Translation(
      id: (json['id'] as int?) ?? 0,
      description: (json['description'] as String?) ?? '',
      authorName: (json['author_name'] as String?) ?? '',
      language: (json['language'] as String?) ?? 'english',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'author_name': authorName,
    'language': language,
  };
}

class Commentary {
  final int id;
  final String description;
  final String authorName;
  final String language;

  const Commentary({
    required this.id,
    required this.description,
    required this.authorName,
    required this.language,
  });

  factory Commentary.fromJson(Map<String, dynamic> json) {
    return Commentary(
      id: (json['id'] as int?) ?? 0,
      description: (json['description'] as String?) ?? '',
      authorName: (json['author_name'] as String?) ?? '',
      language: (json['language'] as String?) ?? 'english',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'author_name': authorName,
    'language': language,
  };
}

class Verse {
  final int chapter;
  final int verseNumber;
  final String slug;
  final String sanskrit;
  final String transliteration;
  final String wordMeanings;
  final List<Translation> translations;
  final List<Commentary> commentaries;

  const Verse({
    required this.chapter,
    required this.verseNumber,
    required this.slug,
    required this.sanskrit,
    required this.transliteration,
    required this.wordMeanings,
    required this.translations,
    required this.commentaries,
  });

  factory Verse.fromApiJson(Map<String, dynamic> json) {
    return Verse(
      chapter: (json['chapter_number'] as int?) ?? 0,
      verseNumber: (json['verse_number'] as int?) ?? 0,
      slug: (json['slug'] as String?) ?? '',
      sanskrit: (json['text'] as String?) ?? '',
      transliteration: (json['transliteration'] as String?) ?? '',
      wordMeanings: (json['word_meanings'] as String?) ?? '',
      translations:
          (json['translations'] as List<dynamic>?)
              ?.map((t) => Translation.fromJson(t as Map<String, dynamic>))
              .toList() ??
          [],
      commentaries:
          (json['commentaries'] as List<dynamic>?)
              ?.map((c) => Commentary.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'chapter_number': chapter,
    'verse_number': verseNumber,
    'slug': slug,
    'text': sanskrit,
    'transliteration': transliteration,
    'word_meanings': wordMeanings,
    'translations': translations.map((t) => t.toJson()).toList(),
    'commentaries': commentaries.map((c) => c.toJson()).toList(),
  };

  String get ref => '$chapter.$verseNumber';
  String get key => '${chapter}_$verseNumber';

  /// Get the best translation for a given language and preferred author.
  String getTranslation({required String language, String? preferredAuthor}) {
    // Try preferred author first
    if (preferredAuthor != null) {
      final match = translations.where(
        (t) => t.language == language && t.authorName == preferredAuthor,
      );
      if (match.isNotEmpty) return match.first.description;
    }

    // Fallback: first translation in that language
    final fallback = translations.where((t) => t.language == language);
    if (fallback.isNotEmpty) return fallback.first.description;

    // Last resort: first English translation
    final english = translations.where((t) => t.language == 'english');
    if (english.isNotEmpty) return english.first.description;

    // Absolute fallback
    return translations.isNotEmpty ? translations.first.description : sanskrit;
  }

  /// Always get English translation for Gemini prompt generation.
  String get englishTranslation => getTranslation(language: 'english');
}
