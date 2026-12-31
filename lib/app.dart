import 'package:flutter/material.dart';

import 'data/repositories/daily_log_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/audio_picker_service.dart';
import 'data/services/notification_service.dart';
import 'ui/app_shell.dart';
import 'ui/core/theme/app_theme.dart';

class AntiCApp extends StatelessWidget {
  const AntiCApp({
    super.key,
    required this.logRepository,
    required this.settingsRepository,
    required this.notificationService,
    required this.audioService,
    this.tabRequestNotifier,
  });

  final DailyLogRepository logRepository;
  final SettingsRepository settingsRepository;
  final NotificationService notificationService;
  final AudioPickerService audioService;
  final ValueNotifier<int>? tabRequestNotifier;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settingsRepository,
      builder: (context, _) {
        return MaterialApp(
          title: 'AntiC',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settingsRepository.settings.themeMode,
          home: AppShell(
            logRepository: logRepository,
            settingsRepository: settingsRepository,
            notificationService: notificationService,
            audioService: audioService,
            tabRequestNotifier: tabRequestNotifier,
          ),
        );
      },
    );
  }
}
