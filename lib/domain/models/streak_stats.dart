/// Derived streak summary computed directly from recorded date keys.
class StreakStats {
  const StreakStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.totalDays,
    required this.thisMonthDays,
    required this.todayPassed,
    required this.yesterdayPassed,
    required this.last7Days,
  });

  /// Active consecutive day count.
  ///
  /// Remains intact if yesterday was passed even when today is not yet marked.
  final int currentStreak;

  /// Longest consecutive run ever recorded.
  final int bestStreak;

  /// Total number of marked days.
  final int totalDays;

  /// Number of marked days in the current calendar month.
  final int thisMonthDays;

  /// Whether today has already been marked as passed.
  final bool todayPassed;

  /// Whether yesterday was marked as passed.
  final bool yesterdayPassed;

  /// Status for the last 7 days ending today (oldest first).
  final List<DayStatus> last7Days;

  /// True when the user has an active streak from yesterday awaiting today's tap.
  bool get isWaitingTodayCheckIn => !todayPassed && currentStreak > 0;
}

/// Lightweight pair representing one day's completion status.
class DayStatus {
  const DayStatus({
    required this.dateKey,
    required this.isPassed,
    required this.isToday,
  });

  final String dateKey;
  final bool isPassed;
  final bool isToday;
}
