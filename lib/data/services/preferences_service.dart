import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

/// Stateless wrapper around `SharedPreferencesAsync` for app settings.
class PreferencesService {
  PreferencesService({SharedPreferencesAsync? prefs}) : _customPrefs = prefs;

  final SharedPreferencesAsync? _customPrefs;
  SharedPreferencesAsync? _lazyPrefs;

  SharedPreferencesAsync get _prefs =>
      _customPrefs ?? (_lazyPrefs ??= SharedPreferencesAsync());

  static const _kThemeMode = 'theme_mode';
  static const _kReminderEnabled = 'reminder_enabled';
  static const _kReminderHour = 'reminder_hour';
  static const _kReminderMinute = 'reminder_minute';
  static const _kSoundType = 'sound_type';
  static const _kCustomSoundUri = 'custom_sound_uri';
  static const _kCustomSoundName = 'custom_sound_name';
  static const _kChannelVersion = 'channel_version';

  Future<AppSettings> load() async {
    final themeRaw = await _prefs.getString(_kThemeMode);
    final reminderEnabled = await _prefs.getBool(_kReminderEnabled) ?? false;
    final reminderHour = await _prefs.getInt(_kReminderHour) ?? 21;
    final reminderMinute = await _prefs.getInt(_kReminderMinute) ?? 0;
    final soundTypeRaw = await _prefs.getString(_kSoundType);
    final customSoundUri = await _prefs.getString(_kCustomSoundUri);
    final customSoundName = await _prefs.getString(_kCustomSoundName);
    final channelVersion = await _prefs.getInt(_kChannelVersion) ?? 1;

    return AppSettings(
      themeMode: _parseThemeMode(themeRaw),
      reminderEnabled: reminderEnabled,
      reminderHour: reminderHour.clamp(0, 23),
      reminderMinute: reminderMinute.clamp(0, 59),
      soundType: soundTypeRaw == NotificationSoundType.customAudio.name
          ? NotificationSoundType.customAudio
          : NotificationSoundType.defaultApp,
      customSoundUri: customSoundUri,
      customSoundName: customSoundName,
      channelVersion: channelVersion,
    );
  }

  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_kThemeMode, settings.themeMode.name);
    await _prefs.setBool(_kReminderEnabled, settings.reminderEnabled);
    await _prefs.setInt(_kReminderHour, settings.reminderHour);
    await _prefs.setInt(_kReminderMinute, settings.reminderMinute);
    await _prefs.setString(_kSoundType, settings.soundType.name);
    await _prefs.setInt(_kChannelVersion, settings.channelVersion);

    if (settings.customSoundUri != null) {
      await _prefs.setString(_kCustomSoundUri, settings.customSoundUri!);
    } else {
      await _prefs.remove(_kCustomSoundUri);
    }

    if (settings.customSoundName != null) {
      await _prefs.setString(_kCustomSoundName, settings.customSoundName!);
    } else {
      await _prefs.remove(_kCustomSoundName);
    }
  }

  ThemeMode _parseThemeMode(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
