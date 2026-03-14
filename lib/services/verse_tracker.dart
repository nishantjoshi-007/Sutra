import 'dart:math';
import 'package:hive/hive.dart';
import 'package:sutra/config/api_constants.dart';

class VerseTracker {
  static const String _boxName = 'usedVerses';
  late Box<List<dynamic>> _box;
  final Random _random = Random();

  Future<void> init() async {
    _box = await Hive.openBox<List<dynamic>>(_boxName);
  }

  /// Get the set of used verse keys (e.g. "2_47").
  Set<String> get usedVerses {
    final stored = _box.get('used', defaultValue: <dynamic>[])!;
    return stored.cast<String>().toSet();
  }

  /// How many verses have been used.
  int get usedCount => usedVerses.length;

  /// Total verses available.
  int get totalCount => ApiConstants.totalVerses;

  /// Pick a random verse that hasn't been used yet.
  /// Returns a (chapter, verseNumber) pair.
  ({int chapter, int verse}) pickRandomUnusedVerse() {
    final used = usedVerses;

    // Build list of all possible verses
    final allVerses = <({int chapter, int verse})>[];
    for (final entry in ApiConstants.chapterVerseCounts.entries) {
      for (int v = 1; v <= entry.value; v++) {
        allVerses.add((chapter: entry.key, verse: v));
      }
    }

    // Filter out used ones
    final available = allVerses
        .where((v) => !used.contains('${v.chapter}_${v.verse}'))
        .toList();

    // If all used, reset and use the full list
    if (available.isEmpty) {
      resetHistory();
      return pickRandomUnusedVerse();
    }

    // Pick random from available
    final pick = available[_random.nextInt(available.length)];
    return pick;
  }

  /// Mark a verse as used.
  Future<void> markUsed(int chapter, int verse) async {
    final used = usedVerses;
    used.add('${chapter}_$verse');
    await _box.put('used', used.toList());
  }

  /// Unmark a verse (e.g. when its wallpaper is deleted).
  Future<void> unmarkUsed(int chapter, int verse) async {
    final used = usedVerses;
    used.remove('${chapter}_$verse');
    await _box.put('used', used.toList());
  }

  /// Check if a specific verse has been used.
  bool isUsed(int chapter, int verse) {
    return usedVerses.contains('${chapter}_$verse');
  }

  /// Reset all verse history — start fresh cycle.
  Future<void> resetHistory() async {
    await _box.put('used', <String>[]);
  }

  /// Check if all verses have been explored.
  bool get allExplored => usedCount >= totalCount;
}
