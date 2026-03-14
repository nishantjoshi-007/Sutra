class ApiConstants {
  // Gita API (via RapidAPI)
  static const String gitaBaseUrl = 'https://bhagavad-gita3.p.rapidapi.com/v2';

  // Gemini API
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  // Chapter verse counts (1-indexed: chapter 1 has 47 verses, etc.)
  static const Map<int, int> chapterVerseCounts = {
    1: 47,
    2: 72,
    3: 43,
    4: 42,
    5: 29,
    6: 47,
    7: 30,
    8: 28,
    9: 34,
    10: 42,
    11: 55,
    12: 20,
    13: 35,
    14: 27,
    15: 20,
    16: 24,
    17: 28,
    18: 78,
  };

  static const int totalVerses = 700;

  // Default translation authors
  static const String defaultEnglishAuthor = 'Swami Sivananda';
  static const String defaultHindiAuthor = 'Swami Ramsukhdas';

  // All known authors from the API
  static const List<String> englishAuthors = [
    'Swami Sivananda',
    'Swami Gambirananda',
    'Swami Adidevananda',
    'Dr. S. Sankaranarayan',
    'Shri Purohit Swami',
  ];

  static const List<String> hindiAuthors = [
    'Swami Ramsukhdas',
    'Swami Tejomayananda',
  ];
}
