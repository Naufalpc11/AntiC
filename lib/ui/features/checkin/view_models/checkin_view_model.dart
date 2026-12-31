import 'package:flutter/foundation.dart';

import '../../../../data/repositories/daily_log_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/notification_service.dart';
import '../../../core/utils/date_key.dart';

/// ViewModel for the interactive `Catat` calendar screen.
class CheckinViewModel extends ChangeNotifier {
  CheckinViewModel({
    required this._logRepository,
    required this._settingsRepository,
    required this._notificationService,
  }) {
    final now = DateTime.now();
    _focusedYear = now.year;
    _focusedMonth = now.month;
    _logRepository.addListener(_onSourceChanged);
  }

  final DailyLogRepository _logRepository;
  final SettingsRepository _settingsRepository;
  final NotificationService _notificationService;

  late int _focusedYear;
  late int _focusedMonth;

  int get focusedYear => _focusedYear;
  int get focusedMonth => _focusedMonth;

  String get focusedMonthLabel =>
      DateKey.formatMonthYear(_focusedYear, _focusedMonth);

  bool get isCurrentMonth {
    final now = DateTime.now();
    return _focusedYear == now.year && _focusedMonth == now.month;
  }

  bool get canGoNextMonth {
    final now = DateTime.now();
    if (_focusedYear < now.year) return true;
    return _focusedYear == now.year && _focusedMonth < now.month;
  }

  int get daysInFocusedMonth =>
      DateKey.daysInMonth(_focusedYear, _focusedMonth);

  /// Leading blank cells before day 1 (Monday = 0 .. Sunday = 6).
  int get leadingEmptyCells =>
      DateTime(_focusedYear, _focusedMonth, 1).weekday - 1;

  int get passedCountInFocusedMonth {
    final prefix =
        '${_focusedYear.toString().padLeft(4, '0')}-${_focusedMonth.toString().padLeft(2, '0')}-';
    return _logRepository.passedKeys
        .where((key) => key.startsWith(prefix))
        .length;
  }

  /// Maximum selectable days count for the month badge (today's day for current month).
  int get elapsedDaysInFocusedMonth {
    final now = DateTime.now();
    if (_focusedYear == now.year && _focusedMonth == now.month) {
      return now.day;
    }
    return daysInFocusedMonth;
  }

  DateTime dateForDay(int day) => DateTime(_focusedYear, _focusedMonth, day);

  bool isPassed(DateTime date) =>
      _logRepository.isPassed(DateKey.fromDate(date));

  bool isToday(DateTime date) => DateKey.isSameDay(date, DateTime.now());

  bool isFuture(DateTime date) => DateKey.isFuture(date);

  void previousMonth() {
    if (_focusedMonth == 1) {
      _focusedYear--;
      _focusedMonth = 12;
    } else {
      _focusedMonth--;
    }
    notifyListeners();
  }

  void nextMonth() {
    if (!canGoNextMonth) return;
    if (_focusedMonth == 12) {
      _focusedYear++;
      _focusedMonth = 1;
    } else {
      _focusedMonth++;
    }
    notifyListeners();
  }

  void jumpToCurrentMonth() {
    final now = DateTime.now();
    _focusedYear = now.year;
    _focusedMonth = now.month;
    notifyListeners();
  }

  /// Toggles any past or present calendar date. Future dates are ignored.
  ///
  /// Returns `null` if blocked (future date), `true` if marked, `false` if unmarked.
  Future<bool?> toggleDate(DateTime date) async {
    if (DateKey.isFuture(date)) return null;

    final key = DateKey.fromDate(date);
    final nowPassed = await _logRepository.toggleDate(key);

    if (key == DateKey.today()) {
      await _notificationService.syncSchedule(
        _settingsRepository.settings,
        todayPassed: nowPassed,
      );
    }

    return nowPassed;
  }

  Future<void> setPassed(DateTime date, bool passed) async {
    final key = DateKey.fromDate(date);
    await _logRepository.setPassed(key, passed);
    if (key == DateKey.today()) {
      await _notificationService.syncSchedule(
        _settingsRepository.settings,
        todayPassed: passed,
      );
    }
  }

  void _onSourceChanged() => notifyListeners();

  @override
  void dispose() {
    _logRepository.removeListener(_onSourceChanged);
    super.dispose();
  }
}
