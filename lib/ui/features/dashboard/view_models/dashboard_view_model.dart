import 'package:flutter/foundation.dart';

import '../../../../data/repositories/daily_log_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/streak_stats.dart';
import '../../../core/utils/date_key.dart';

/// ViewModel for the Dashboard screen displaying real-time streak progress.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this._logRepository,
    required this._settingsRepository,
    required this._notificationService,
  }) {
    _logRepository.addListener(_onSourceChanged);
    _settingsRepository.addListener(_onSourceChanged);
  }

  final DailyLogRepository _logRepository;
  final SettingsRepository _settingsRepository;
  final NotificationService _notificationService;

  StreakStats get stats => _logRepository.getStats();

  bool get reminderEnabled => _settingsRepository.settings.reminderEnabled;

  String get reminderTimeLabel => DateKey.formatTime(
    _settingsRepository.settings.reminderHour,
    _settingsRepository.settings.reminderMinute,
  );

  String get todayLabel => DateKey.formatFullDate(DateTime.now());

  void _onSourceChanged() => notifyListeners();

  Future<bool> toggleToday() async {
    final nowPassed = await _logRepository.toggleToday();
    await _notificationService.syncSchedule(
      _settingsRepository.settings,
      todayPassed: nowPassed,
    );
    return nowPassed;
  }

  @override
  void dispose() {
    _logRepository.removeListener(_onSourceChanged);
    _settingsRepository.removeListener(_onSourceChanged);
    super.dispose();
  }
}
