import 'package:flutter/material.dart';

/// Sound source used for daily reminder notifications.
enum NotificationSoundType {
  defaultApp,
  customAudio,
}

/// Immutable snapshot of user preferences stored locally.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.reminderEnabled = false,
    this.reminderHour = 21,
    this.reminderMinute = 0,
    this.soundType = NotificationSoundType.defaultApp,
    this.customSoundUri,
    this.customSoundName,
    this.channelVersion = 1,
  });

  final ThemeMode themeMode;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final NotificationSoundType soundType;
  final String? customSoundUri;
  final String? customSoundName;
  final int channelVersion;

  bool get hasValidCustomSound =>
      soundType == NotificationSoundType.customAudio &&
      customSoundUri != null &&
      customSoundUri!.isNotEmpty;

  String get soundLabel => hasValidCustomSound
      ? (customSoundName ?? 'Audio kustom')
      : 'Suara bawaan aplikasi';

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    NotificationSoundType? soundType,
    String? customSoundUri,
    String? customSoundName,
    bool clearCustomSound = false,
    int? channelVersion,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      soundType: soundType ?? this.soundType,
      customSoundUri: clearCustomSound
          ? null
          : (customSoundUri ?? this.customSoundUri),
      customSoundName: clearCustomSound
          ? null
          : (customSoundName ?? this.customSoundName),
      channelVersion: channelVersion ?? this.channelVersion,
    );
  }
}
