import 'package:flutter/material.dart';

import '../../../../data/repositories/daily_log_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/audio_picker_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../core/utils/date_key.dart';

/// ViewModel managing theme, daily reminder scheduling, permissions,
/// and custom notification sounds.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this._settingsRepository,
    required this._logRepository,
    required this._notificationService,
    required this._audioService,
  }) {
    _settingsRepository.addListener(_onSourceChanged);
  }

  final SettingsRepository _settingsRepository;
  final DailyLogRepository _logRepository;
  final NotificationService _notificationService;
  final AudioPickerService _audioService;

  bool _notificationsAllowed = true;
  bool _exactAlarmAllowed = true;
  bool _batteryUnrestricted = true;
  bool _isBusy = false;

  AppSettings get settings => _settingsRepository.settings;
  bool get notificationsAllowed => _notificationsAllowed;
  bool get exactAlarmAllowed => _exactAlarmAllowed;
  bool get batteryUnrestricted => _batteryUnrestricted;
  bool get isBusy => _isBusy;

  bool get _todayPassed => _logRepository.isPassed(DateKey.today());

  String get reminderTimeLabel =>
      DateKey.formatTime(settings.reminderHour, settings.reminderMinute);

  void _onSourceChanged() => notifyListeners();

  Future<void> refreshPermissionStatus() async {
    _notificationsAllowed = await _notificationService
        .areNotificationsEnabled();
    _exactAlarmAllowed = await _notificationService.canScheduleExactAlarms();
    _batteryUnrestricted = await _audioService
        .isIgnoringBatteryOptimizations();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _settingsRepository.setThemeMode(mode);
  }

  /// Enables or disables the daily reminder notification.
  ///
  /// Returns an optional user-facing warning message if permissions are missing.
  Future<String?> setReminderEnabled(bool enabled) async {
    String? warning;
    if (enabled) {
      final perms = await _notificationService.requestPermissions();
      _notificationsAllowed = perms.notificationsGranted;
      _exactAlarmAllowed = perms.exactAlarmGranted;

    if (!perms.notificationsGranted) {
      warning = 'Izin notifikasi belum aktif.';
    } else if (!perms.exactAlarmGranted) {
      warning = 'Izin alarm tepat waktu belum aktif.';
    }
    }

    final next = settings.copyWith(reminderEnabled: enabled);
    await _settingsRepository.update(next);
    await _notificationService.syncSchedule(next, todayPassed: _todayPassed);
    notifyListeners();
    return warning;
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    final next = settings.copyWith(
      reminderHour: time.hour,
      reminderMinute: time.minute,
    );
    await _settingsRepository.update(next);
    await _notificationService.syncSchedule(next, todayPassed: _todayPassed);
  }

  Future<void> useDefaultSound() async {
    await _audioService.stopPreview();
    final oldVersion = settings.channelVersion;
    final next = settings.copyWith(
      soundType: NotificationSoundType.defaultApp,
      channelVersion: oldVersion + 1,
    );
    await _settingsRepository.update(next);
    await _notificationService.deleteOldChannel(oldVersion);
    await _notificationService.syncSchedule(next, todayPassed: _todayPassed);
  }

  /// Opens the native Android audio picker and switches the notification channel
  /// to a fresh channel ID bound to the newly chosen audio file.
  Future<String?> pickAndUseCustomSound() async {
    _isBusy = true;
    notifyListeners();
    try {
      await _audioService.stopPreview();
      final picked = await _audioService.pickCustomAudio();
      if (picked == null) return null;

      final oldVersion = settings.channelVersion;
      final next = settings.copyWith(
        soundType: NotificationSoundType.customAudio,
        customSoundUri: picked.uri,
        customSoundName: picked.name,
        channelVersion: oldVersion + 1,
      );
      await _settingsRepository.update(next);
      await _notificationService.deleteOldChannel(oldVersion);
      await _notificationService.syncSchedule(next, todayPassed: _todayPassed);
      return picked.name;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> previewDefaultSound() async {
    await _audioService.previewSound(useCustom: false);
  }

  Future<void> previewCustomSound() async {
    final uri = settings.customSoundUri;
    if (uri == null || uri.isEmpty) return;
    await _audioService.grantSoundPermission(uri);
    await _audioService.previewSound(useCustom: true, uri: uri);
  }

  Future<void> stopPreview() => _audioService.stopPreview();

  Future<String?> sendTestNotification() async {
    final perms = await _notificationService.requestPermissions();
    _notificationsAllowed = perms.notificationsGranted;
    _exactAlarmAllowed = perms.exactAlarmGranted;
    notifyListeners();

    if (!perms.notificationsGranted) {
      return 'Aktifkan izin notifikasi terlebih dahulu untuk melihat tes pop-up.';
    }

    await _notificationService.showTestNotification(settings);
    return null;
  }

  Future<void> openNotificationSettings() =>
      _audioService.openNotificationSettings();

  Future<void> openBatterySettings() => _audioService.openBatterySettings();

  Future<void> clearAllLogs() async {
    await _logRepository.clearAll();
    await _notificationService.syncSchedule(settings, todayPassed: false);
  }

  @override
  void dispose() {
    _audioService.stopPreview();
    _settingsRepository.removeListener(_onSourceChanged);
    super.dispose();
  }
}
