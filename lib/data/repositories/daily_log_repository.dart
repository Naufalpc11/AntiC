import 'package:flutter/foundation.dart';

import '../../domain/models/daily_log.dart';
import '../../domain/models/streak_stats.dart';
import '../../domain/streak_calculator.dart';
import '../../ui/core/utils/date_key.dart';
import '../services/database_service.dart';

/// Single source of truth for recorded check-in dates and cached streak stats.
class DailyLogRepository extends ChangeNotifier {
  DailyLogRepository({required this._databaseService});

  final DatabaseService _databaseService;

  final Set<String> _passedKeys = <String>{};
  Set<String>? _unmodifiableView;
  StreakStats? _cachedStats;
  String? _cachedStatsDayKey;
  bool _isLoaded = false;

  Set<String> get passedKeys =>
      _unmodifiableView ??= Set<String>.unmodifiable(_passedKeys);

  bool get isLoaded => _isLoaded;

  /// Returns cached [StreakStats] for the current calendar day to avoid
  /// re-sorting all logs on every widget rebuild.
  StreakStats getStats([DateTime? now]) {
    if (now != null) {
      return StreakCalculator.compute(_passedKeys, now: now);
    }
    final todayKey = DateKey.today();
    if (_cachedStats == null || _cachedStatsDayKey != todayKey) {
      _cachedStatsDayKey = todayKey;
      _cachedStats = StreakCalculator.compute(_passedKeys);
    }
    return _cachedStats!;
  }

  bool isPassed(String dateKey) => _passedKeys.contains(dateKey);

  void _invalidateAndNotify() {
    _unmodifiableView = null;
    _cachedStats = null;
    _cachedStatsDayKey = null;
    notifyListeners();
  }

  Future<void> load() async {
    final logs = await _databaseService.getAllLogs();
    _passedKeys
      ..clear()
      ..addAll(logs.map((log) => log.dateKey));
    _isLoaded = true;
    _invalidateAndNotify();
  }

  /// Toggles the given [dateKey]. Returns `true` if now marked, `false` if unmarked.
  Future<bool> toggleDate(String dateKey) async {
    final nowPassed = !_passedKeys.contains(dateKey);
    await setPassed(dateKey, nowPassed);
    return nowPassed;
  }

  /// Explicitly sets whether [dateKey] is marked as passed.
  Future<void> setPassed(String dateKey, bool passed) async {
    if (passed) {
      if (_passedKeys.contains(dateKey)) return;
      await _databaseService.upsertLog(
        DailyLog(dateKey: dateKey, passedAt: DateTime.now()),
      );
      _passedKeys.add(dateKey);
    } else {
      if (!_passedKeys.contains(dateKey)) return;
      await _databaseService.deleteLog(dateKey);
      _passedKeys.remove(dateKey);
    }
    _invalidateAndNotify();
  }

  Future<bool> toggleToday([DateTime? now]) => toggleDate(DateKey.today(now));

  /// Invalidates cached stats when the calendar day rolls over.
  void notifyDayChanged() => _invalidateAndNotify();

  Future<void> clearAll() async {
    await _databaseService.clearAllLogs();
    _passedKeys.clear();
    _invalidateAndNotify();
  }
}
