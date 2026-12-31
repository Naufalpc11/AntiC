import 'package:antic/domain/streak_calculator.dart';
import 'package:antic/ui/core/utils/date_key.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StreakCalculator', () {
    test('returns zeros when no dates are marked', () {
      final stats = StreakCalculator.compute(
        {},
        now: DateTime(2026, 12, 31, 9, 0),
      );

      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 0);
      expect(stats.totalDays, 0);
      expect(stats.todayPassed, isFalse);
      expect(stats.isWaitingTodayCheckIn, isFalse);
      expect(stats.last7Days.length, 7);
    });

    test('keeps streak active when yesterday is marked and today is pending', () {
      final stats = StreakCalculator.compute(
        {'2026-12-28', '2026-12-29', '2026-12-30'},
        now: DateTime(2026, 12, 31, 8, 0),
      );

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
      expect(stats.todayPassed, isFalse);
      expect(stats.yesterdayPassed, isTrue);
      expect(stats.isWaitingTodayCheckIn, isTrue);
    });

    test('increments streak once today is marked', () {
      final stats = StreakCalculator.compute(
        {'2026-12-28', '2026-12-29', '2026-12-30', '2026-12-31'},
        now: DateTime(2026, 12, 31, 10, 0),
      );

      expect(stats.currentStreak, 4);
      expect(stats.bestStreak, 4);
      expect(stats.todayPassed, isTrue);
      expect(stats.isWaitingTodayCheckIn, isFalse);
      expect(stats.thisMonthDays, 4);
    });

    test('resets current streak when yesterday is missed while preserving best', () {
      final stats = StreakCalculator.compute(
        {'2026-12-20', '2026-12-21', '2026-12-22', '2026-12-23', '2026-12-29'},
        now: DateTime(2026, 12, 31, 12, 0),
      );

      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 4);
      expect(stats.totalDays, 5);
    });

    test('handles year boundary and leap day accurately', () {
      final newYearStats = StreakCalculator.compute(
        {'2026-12-30', '2026-12-31', '2027-01-01'},
        now: DateTime(2027, 1, 1, 7, 0),
      );
      expect(newYearStats.currentStreak, 3);
      expect(newYearStats.thisMonthDays, 1);

      final leapStats = StreakCalculator.compute(
        {'2024-02-28', '2024-02-29', '2024-03-01'},
        now: DateTime(2024, 3, 1, 7, 0),
      );
      expect(leapStats.currentStreak, 3);
      expect(leapStats.bestStreak, 3);
    });

    test('ignores future dates in streak calculations', () {
      final stats = StreakCalculator.compute(
        {'2026-12-31', '2027-01-01', '2027-01-02'},
        now: DateTime(2026, 12, 31, 9, 0),
      );

      expect(stats.currentStreak, 1);
      expect(stats.bestStreak, 1);
      expect(stats.totalDays, 1);
    });
  });

  group('DateKey', () {
    test('formats dates and times cleanly', () {
      expect(DateKey.fromDate(DateTime(2026, 1, 5)), '2026-01-05');
      expect(DateKey.formatTime(7, 5), '07:05');
      expect(DateKey.addDays('2026-12-31', 1), '2027-01-01');
      expect(DateKey.daysInMonth(2024, 2), 29);
      expect(DateKey.daysInMonth(2026, 2), 28);
    });
  });
}
