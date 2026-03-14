import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:hive/hive.dart';

class RateLimiter {
  static const int defaultMaxPerDay = 5;
  static const String _keyDate = 'gen_date';
  static const String _keyCount = 'gen_count';

  /// Get the user-configured daily limit.
  int get maxPerDay {
    final box = Hive.box('settings');
    return (box.get('dailyLimit', defaultValue: defaultMaxPerDay) as num)
        .toInt();
  }

  /// Check if generation is allowed today.
  Future<bool> canGenerate() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final savedDate = prefs.getString(_keyDate) ?? '';

    if (savedDate != today) {
      // New day — reset
      await prefs.setString(_keyDate, today);
      await prefs.setInt(_keyCount, 0);
      return true;
    }

    final count = prefs.getInt(_keyCount) ?? 0;
    return count < maxPerDay;
  }

  /// Record a generation (increment daily counter).
  Future<void> recordGeneration() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final savedDate = prefs.getString(_keyDate) ?? '';

    if (savedDate != today) {
      await prefs.setString(_keyDate, today);
      await prefs.setInt(_keyCount, 1);
    } else {
      final count = prefs.getInt(_keyCount) ?? 0;
      await prefs.setInt(_keyCount, count + 1);
    }
  }

  /// How many generations remain today.
  Future<int> remainingToday() async {
    final limit = maxPerDay;
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final savedDate = prefs.getString(_keyDate) ?? '';

    if (savedDate != today) return limit;
    final count = prefs.getInt(_keyCount) ?? 0;
    return (limit - count).clamp(0, limit);
  }

  /// How many have been used today.
  Future<int> usedToday() async {
    final remaining = await remainingToday();
    return maxPerDay - remaining;
  }
}
