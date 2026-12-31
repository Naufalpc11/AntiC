import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/app_settings.dart';
import 'audio_picker_service.dart';

/// Handles local daily reminder scheduling, dynamic sound channels,
/// pop-up (heads-up) alerts, lock screen visibility, and smart today-skip.
class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    AudioPickerService? audioService,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _audioService = audioService ?? AudioPickerService();

  static const int _baseScheduleId = 1000;
  static const int _rollingDays = 14;
  static const int _testNotificationId = 9001;
  static const String _channelPrefix = 'antic_reminder_v';
  static const String _channelName = 'Pengingat Harian AntiC';
  static const String _channelDescription =
      'Pengingat harian untuk menandai hari ini telah lolos.';

  final FlutterLocalNotificationsPlugin _plugin;
  final AudioPickerService _audioService;
  VoidCallback? _onNotificationTap;
  bool _initialized = false;

  Future<void> initialize({VoidCallback? onNotificationTap}) async {
    if (_initialized) return;
    _onNotificationTap = onNotificationTap;

    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Makassar'));
    }

    const androidInit = AndroidInitializationSettings('ic_stat_check');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (_) {
        _onNotificationTap?.call();
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _onNotificationTap?.call();
    }

    _initialized = true;
  }

  /// Requests Android 13+ notification permission and Android 12+/14+ exact alarm access.
  Future<({bool notificationsGranted, bool exactAlarmGranted})>
  requestPermissions() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      return (notificationsGranted: true, exactAlarmGranted: true);
    }

    final notifGranted =
        await android.requestNotificationsPermission() ??
        await android.areNotificationsEnabled() ??
        false;

    var exactGranted = await android.canScheduleExactNotifications() ?? false;
    if (!exactGranted) {
      exactGranted = await android.requestExactAlarmsPermission() ?? false;
    }

    return (
      notificationsGranted: notifGranted,
      exactAlarmGranted: exactGranted,
    );
  }

  Future<bool> areNotificationsEnabled() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    return await android.areNotificationsEnabled() ?? false;
  }

  Future<bool> canScheduleExactAlarms() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    return await android.canScheduleExactNotifications() ?? false;
  }

  String channelIdFor(AppSettings settings) =>
      '$_channelPrefix${settings.channelVersion}';

  /// Removes an obsolete channel ID so Android Settings stays tidy when sounds change.
  Future<void> deleteOldChannel(int oldVersion) async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    try {
      await android.deleteNotificationChannel(
        channelId: '$_channelPrefix$oldVersion',
      );
    } catch (_) {
      // Safe to ignore if the channel never existed.
    }
  }

  Future<AndroidNotificationDetails> _buildAndroidDetails(
    AppSettings settings,
  ) async {
    final useCustom = settings.hasValidCustomSound;
    if (useCustom) {
      await _audioService.grantSoundPermission(settings.customSoundUri!);
    }

    final sound = useCustom
        ? UriAndroidNotificationSound(settings.customSoundUri!)
        : const RawResourceAndroidNotificationSound('default_reminder');

    final channelId = channelIdFor(settings);
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android != null) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
          playSound: true,
          sound: sound,
          enableVibration: true,
          showBadge: true,
          audioAttributesUsage: AudioAttributesUsage.notification,
        ),
      );
    }

    return AndroidNotificationDetails(
      channelId,
      _channelName,
      channelDescription: _channelDescription,
      icon: 'ic_stat_check',
      importance: Importance.max,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
      playSound: true,
      sound: sound,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
      ticker: 'Waktunya menandai hari ini lolos',
    );
  }

  /// Reschedules a 14-day rolling window of reminders.
  ///
  /// When [todayPassed] is true, today's reminder is skipped cleanly so the user
  /// is not nagged after already checking in.
  Future<void> syncSchedule(
    AppSettings settings, {
    required bool todayPassed,
  }) async {
    if (!_initialized) return;

    await _cancelScheduledWindow();
    if (!settings.reminderEnabled) return;

    final androidDetails = await _buildAndroidDetails(settings);
    final details = NotificationDetails(android: androidDetails);

    final exactAllowed = await canScheduleExactAlarms();
    final scheduleMode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final now = tz.TZDateTime.now(tz.local);
    var startOffset = 0;
    final todayTarget = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      settings.reminderHour,
      settings.reminderMinute,
    );

    if (todayPassed || !todayTarget.isAfter(now)) {
      startOffset = 1;
    }

    for (var i = 0; i < _rollingDays; i++) {
      final target = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + startOffset + i,
        settings.reminderHour,
        settings.reminderMinute,
      );

      await _plugin.zonedSchedule(
        id: _baseScheduleId + i,
        title: 'Sudah lolos hari ini?',
        body: 'Buka menu Catat untuk menandai hari ini dan jaga streakmu tetap menyala.',
        scheduledDate: target,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'open_checkin',
      );
    }
  }

  /// Fires an immediate test notification using the currently configured channel and sound.
  Future<void> showTestNotification(AppSettings settings) async {
    if (!_initialized) return;

    final androidDetails = await _buildAndroidDetails(settings);
    await _plugin.show(
      id: _testNotificationId,
      title: 'Tes Pengingat AntiC',
      body: 'Notifikasi pop-up, layar kunci, dan suara (${settings.soundLabel}) siap digunakan.',
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: 'open_checkin',
    );
  }

  Future<void> _cancelScheduledWindow() async {
    for (var i = 0; i < _rollingDays; i++) {
      await _plugin.cancel(id: _baseScheduleId + i);
    }
  }
}
