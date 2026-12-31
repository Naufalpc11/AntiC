import '../ui/core/utils/date_key.dart';
import 'models/streak_stats.dart';

/// Pure calculator that derives streak statistics from `YYYY-MM-DD` date keys.
class StreakCalculator {
  const StreakCalculator._();

  static StreakStats compute(Set<String> rawDateKeys, {DateTime? now}) {
    final todayDate = DateKey.dateOnly(now ?? DateTime.now());
    final todayKey = DateKey.fromDate(todayDate);
    final yesterdayKey = DateKey.addDays(todayKey, -1);

    // Ignore any accidental future dates when computing streak metrics.
    final validKeys = rawDateKeys
        .where((key) => key.compareTo(todayKey) <= 0)
        .toSet();

    final todayPassed = validKeys.contains(todayKey);
    final yesterdayPassed = validKeys.contains(yesterdayKey);

    // Current streak starts from today if marked, or yesterday if today is pending.
    var currentStreak = 0;
    if (todayPassed || yesterdayPassed) {
      var cursor = todayPassed ? todayKey : yesterdayKey;
      while (validKeys.contains(cursor)) {
        currentStreak++;
        cursor = DateKey.addDays(cursor, -1);
      }
    }

    // Best streak scans sorted calendar keys in ascending order.
    final sorted = validKeys.toList()..sort();
    var bestStreak = 0;
    var running = 0;
    String? previousKey;

    for (final key in sorted) {
      if (previousKey != null && DateKey.addDays(previousKey, 1) == key) {
        running++;
      } else {
        running = 1;
      }
      if (running > bestStreak) {
        bestStreak = running;
      }
      previousKey = key;
    }

    final monthPrefix = todayKey.substring(0, 7);
    final thisMonthDays =
        validKeys.where((key) => key.startsWith(monthPrefix)).length;

    final last7Days = List<DayStatus>.generate(7, (index) {
      final offset = index - 6;
      final key = DateKey.addDays(todayKey, offset);
      return DayStatus(
        dateKey: key,
        isPassed: validKeys.contains(key),
        isToday: offset == 0,
      );
    });

    return StreakStats(
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalDays: validKeys.length,
      thisMonthDays: thisMonthDays,
      todayPassed: todayPassed,
      yesterdayPassed: yesterdayPassed,
      last7Days: last7Days,
    );
  }
}
