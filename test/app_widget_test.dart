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

  @override
  Future<bool> isIgnoringBatteryOptimizations() async => true;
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
    bool force = false,
  }) async {
    syncCount++;
    lastTodayPassed = todayPassed;
  }

  @override
  Future<void> deleteOldChannel(int oldVersion) async {}
}

void main() {
  testWidgets(
    'navigates 3 tabs, opens notification page with wheel picker, and updates streak',
    (tester) async {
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

      // Verify 3 bottom tabs exist.
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Catat'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);

      // Mark today from Dashboard.
      expect(find.text('Tandai hari ini'), findsOneWidget);
      await tester.tap(find.text('Tandai hari ini'));
      await tester.pumpAndSettle();

      expect(find.text('Selesai'), findsOneWidget);
      expect(notif.lastTodayPassed, isTrue);
      expect(logRepo.getStats().currentStreak, 1);

      // Switch to Catat tab.
      await tester.tap(find.text('Catat'));
      await tester.pumpAndSettle();
      expect(find.text('Progres bulan ini'), findsOneWidget);

      // Switch to Pengaturan tab.
      await tester.tap(find.text('Pengaturan'));
      await tester.pumpAndSettle();
      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Pengingat & Suara'), findsOneWidget);

      // Toggle theme to dark mode.
      await tester.tap(find.text('Gelap'));
      await tester.pumpAndSettle();
      expect(settingsRepo.settings.themeMode, ThemeMode.dark);

      // Open dedicated Notification Settings page.
      await tester.tap(find.text('Pengingat & Suara'));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Bawaan aplikasi'), findsOneWidget);
      expect(find.text('Audio dari HP'), findsOneWidget);
      expect(find.text('Optimasi baterai'), findsOneWidget);

      // Open wheel time picker (no dial circle!).
      await tester.tap(find.text('Jam'));
      await tester.pumpAndSettle();
      expect(find.text('Jam pengingat'), findsOneWidget);
      expect(find.text('Simpan'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
    },
  );
}
