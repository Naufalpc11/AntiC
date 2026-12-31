import 'package:flutter/foundation.dart';

import '../../domain/models/daily_log.dart';
import '../../domain/models/streak_stats.dart';
import '../../domain/streak_calculator.dart';
import '../../ui/core/utils/date_key.dart';
import '../services/database_service.dart';

/// Single source of truth for recorded check-in dates and derived streak stats.
class DailyLogRepository extends ChangeNotifier {
  DailyLogRepository({required this._databaseService});

  final DatabaseService _databaseService;

  final Set<String> _passedKeys = <String>{};
  bool _isLoaded = false;

  Set<String> get passedKeys => Set<String>.unmodifiable(_passedKeys);
  bool get isLoaded => _isLoaded;

  StreakStats getStats([DateTime? now]) =>
      StreakCalculator.compute(_passedKeys, now: now);

  bool isPassed(String dateKey) => _passedKeys.contains(dateKey);

  Future<void> load() async {
    final logs = await _databaseService.getAllLogs();
    _passedKeys
      ..clear()
      ..addAll(logs.map((log) => log.dateKey));
    _isLoaded = true;
    notifyListeners();
  }

  /// Toggles the given [dateKey]. Returns `true` if now marked, `false` if unmarked.
  Future<bool> toggleDate(String dateKey) async {
    if (_passedKeys.contains(dateKey)) {
      await _databaseService.deleteLog(dateKey);
      _passedKeys.remove(dateKey);
      notifyListeners();
      return false;
    } else {
      final log = DailyLog(dateKey: dateKey, passedAt: DateTime.now());
      await _databaseService.upsertLog(log);
      _passedKeys.add(dateKey);
      notifyListeners();
      return true;
    }
  }

  /// Explicitly marks [dateKey] as passed (used by undo snackbar actions).
  Future<void> setPassed(String dateKey, bool passed) async {
    if (passed) {
      if (_passedKeys.contains(dateKey)) return;
      final log = DailyLog(dateKey: dateKey, passedAt: DateTime.now());
      await _databaseService.upsertLog(log);
      _passedKeys.add(dateKey);
    } else {
      if (!_passedKeys.contains(dateKey)) return;
      await _databaseService.deleteLog(dateKey);
      _passedKeys.remove(dateKey);
    }
    notifyListeners();
  }

  Future<bool> toggleToday([DateTime? now]) => toggleDate(DateKey.today(now));

  /// Refreshes listeners when the calendar day rolls over while the app resumes.
  void notifyDayChanged() => notifyListeners();

  Future<void> clearAll() async {
    await _databaseService.clearAllLogs();
    _passedKeys.clear();
    notifyListeners();
  }
}
