import 'package:antic/app.dart';
import 'package:antic/data/repositories/daily_log_repository.dart';
import 'package:antic/data/repositories/settings_repository.dart';
import 'package:antic/data/services/audio_picker_service.dart';
import 'package:antic/data/services/database_service.dart';
import 'package:antic/data/services/notification_service.dart';
import 'package:antic/data/services/preferences_service.dart';
import 'package:antic/domain/models/app_settings.dart';
import 'package:antic/domain/models/daily_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDatabaseService extends DatabaseService {
  final Map<String, DailyLog> _store = {};

  @override
  Future<List<DailyLog>> getAllLogs() async => _store.values.toList();

  @override
  Future<void> upsertLog(DailyLog log) async {
    _store[log.dateKey] = log;
  }

  @override
  Future<void> deleteLog(String dateKey) async {
    _store.remove(dateKey);
  }

  @override
  Future<void> clearAllLogs() async {
    _store.clear();
  }
}

class _FakePreferencesService extends PreferencesService {
  AppSettings _settings = const AppSettings();

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
  }
}

class _FakeAudioService extends AudioPickerService {
  @override
  Future<void> stopPreview() async {}

  @override
  Future<bool> grantSoundPermission(String uri) async => true;
}

class _FakeNotificationService extends NotificationService {
  int syncCount = 0;
  bool? lastTodayPassed;

  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<bool> canScheduleExactAlarms() async => true;

  @override
  Future<void> syncSchedule(
    AppSettings settings, {
    required bool todayPassed,
  }) async {
    syncCount++;
    lastTodayPassed = todayPassed;
  }

  @override
  Future<void> deleteOldChannel(int oldVersion) async {}
}

void main() {
  testWidgets('navigates 3 tabs and updates streak when checking in today', (
    tester,
  ) async {
    final db = _FakeDatabaseService();
    final prefs = _FakePreferencesService();
    final audio = _FakeAudioService();
    final notif = _FakeNotificationService();

    final logRepo = DailyLogRepository(databaseService: db);
    final settingsRepo = SettingsRepository(preferencesService: prefs);
    await logRepo.load();
    await settingsRepo.load();

    await tester.pumpWidget(
      AntiCApp(
        logRepository: logRepo,
        settingsRepository: settingsRepo,
        notificationService: notif,
        audioService: audio,
      ),
    );
    await tester.pumpAndSettle();

    // Verify 3 navigation destinations exist.
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Catat'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);

    // Check in today directly from Dashboard.
    expect(find.text('Tandai Hari Ini Lolos'), findsOneWidget);
    await tester.tap(find.text('Tandai Hari Ini Lolos'));
    await tester.pumpAndSettle();

    expect(find.text('Hari ini sudah lolos!'), findsOneWidget);
    expect(notif.lastTodayPassed, isTrue);
    expect(logRepo.getStats().currentStreak, 1);

    // Switch to Catat tab.
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();
    expect(find.text('Ketuk tanggal untuk menandai atau membatalkan.'), findsOneWidget);

    // Switch to Pengaturan tab.
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Tema Aplikasi'), findsOneWidget);
    expect(find.text('Suara bawaan aplikasi'), findsOneWidget);
    expect(find.text('Pilih audio dari HP'), findsOneWidget);

    // Toggle theme to dark mode and confirm state updates.
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(settingsRepo.settings.themeMode, ThemeMode.dark);
  });
}
