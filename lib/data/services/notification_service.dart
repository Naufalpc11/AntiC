import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/app_settings.dart';
import '../../ui/core/utils/date_key.dart';
import 'audio_picker_service.dart';

/// Handles local daily reminder scheduling, dynamic sound channels,
/// heads-up pop-up alerts, lock screen visibility, and smart today-skip.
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
  static const String _channelName = 'Pengingat Harian';
  static const String _channelDescription =
      'Notifikasi pengingat untuk menandai hari ini.';
  static const Color _accentBlue = Color(0xFF1A73E8);

  final FlutterLocalNotificationsPlugin _plugin;
  final AudioPickerService _audioService;

  VoidCallback? _onNotificationTap;
  bool _initialized = false;
  int? _preparedChannelVersion;
  String? _lastScheduleSignature;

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
      onDidReceiveNotificationResponse: (_) => _onNotificationTap?.call(),
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _onNotificationTap?.call();
    }

    _initialized = true;
  }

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
    } catch (_) {}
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
    if (_preparedChannelVersion != settings.channelVersion) {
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
      _preparedChannelVersion = settings.channelVersion;
    }

    return AndroidNotificationDetails(
      channelId,
      _channelName,
      channelDescription: _channelDescription,
      icon: 'ic_stat_check',
      color: _accentBlue,
      importance: Importance.max,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
      playSound: true,
      sound: sound,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
      ticker: 'Pengingat AntiC',
    );
  }

  /// Schedules a 14-day rolling window of reminders, skipping today if already marked.
  ///
  /// Uses a lightweight signature so repeated app resumes don't churn AlarmManager.
  Future<void> syncSchedule(
    AppSettings settings, {
    required bool todayPassed,
    bool force = false,
  }) async {
    if (!_initialized) return;

    final exactAllowed = await canScheduleExactAlarms();
    final todayKey = DateKey.today();
    final signature =
        '${settings.reminderEnabled}|${settings.reminderHour}:${settings.reminderMinute}|'
        '${settings.channelVersion}|$todayPassed|$todayKey|$exactAllowed';

    if (!force && signature == _lastScheduleSignature) return;
    _lastScheduleSignature = signature;

    await _cancelScheduledWindow();
    if (!settings.reminderEnabled) return;

    final androidDetails = await _buildAndroidDetails(settings);
    final details = NotificationDetails(android: androidDetails);
    final scheduleMode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final now = tz.TZDateTime.now(tz.local);
    final todayTarget = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      settings.reminderHour,
      settings.reminderMinute,
    );
    final startOffset = (todayPassed || !todayTarget.isAfter(now)) ? 1 : 0;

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
        title: 'Tandai hari ini',
        body: 'Buka Catat untuk menjaga streakmu.',
        scheduledDate: target,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'open_checkin',
      );
    }
  }

  Future<void> showTestNotification(AppSettings settings) async {
    if (!_initialized) return;

    final androidDetails = await _buildAndroidDetails(settings);
    await _plugin.show(
      id: _testNotificationId,
      title: 'Pengingat AntiC',
      body: 'Notifikasi aktif (${settings.soundLabel}).',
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
