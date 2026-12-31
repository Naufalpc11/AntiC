import 'package:flutter/material.dart';

import 'app.dart';
import 'data/repositories/daily_log_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/audio_picker_service.dart';
import 'data/services/database_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/preferences_service.dart';
import 'ui/core/utils/date_key.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final databaseService = DatabaseService();
  final preferencesService = PreferencesService();
  final audioService = AudioPickerService();
  final notificationService = NotificationService(audioService: audioService);

  final logRepository = DailyLogRepository(databaseService: databaseService);
  final settingsRepository = SettingsRepository(
    preferencesService: preferencesService,
  );

  // Switch straight to the `Catat` tab (index 1) when opened via reminder notification.
  final tabRequestNotifier = ValueNotifier<int>(0);

  await Future.wait([
    logRepository.load(),
    settingsRepository.load(),
  ]);

  await notificationService.initialize(
    onNotificationTap: () {
      tabRequestNotifier.value = 1;
    },
  );

  // Keep scheduled reminders synced with current settings and today's check-in state.
  await notificationService.syncSchedule(
    settingsRepository.settings,
    todayPassed: logRepository.isPassed(DateKey.today()),
  );

  runApp(
    AntiCApp(
      logRepository: logRepository,
      settingsRepository: settingsRepository,
      notificationService: notificationService,
      audioService: audioService,
      tabRequestNotifier: tabRequestNotifier,
    ),
  );
}
