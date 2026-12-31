import 'package:flutter/services.dart';

/// Metadata returned when a user selects a custom audio file from the device.
class PickedAudio {
  const PickedAudio({
    required this.uri,
    required this.name,
    required this.localPath,
  });

  final String uri;
  final String name;
  final String localPath;
}

/// Bridge to the native Android audio picker, preview player, and settings intents.
class AudioPickerService {
  static const MethodChannel _channel = MethodChannel(
    'com.naufalpc11.antic/audio',
  );

  Future<PickedAudio?> pickCustomAudio() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'pickCustomAudio',
    );
    if (result == null) return null;

    final uri = result['uri'] as String?;
    final name = result['name'] as String?;
    final localPath = result['localPath'] as String?;
    if (uri == null || uri.isEmpty) return null;

    return PickedAudio(
      uri: uri,
      name: (name == null || name.isEmpty) ? 'Audio kustom' : name,
      localPath: localPath ?? '',
    );
  }

  Future<bool> grantSoundPermission(String uri) async {
    try {
      final granted = await _channel.invokeMethod<bool>(
        'grantSoundPermission',
        {'uri': uri},
      );
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> previewSound({required bool useCustom, String? uri}) async {
    await _channel.invokeMethod<bool>('previewSound', {
      'sourceType': useCustom ? 'custom' : 'default',
      'uri': uri,
    });
  }

  Future<void> stopPreview() async {
    try {
      await _channel.invokeMethod<bool>('stopPreview');
    } catch (_) {
      // Ignore if preview is not active.
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod<bool>('openNotificationSettings');
    } catch (_) {}
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openBatterySettings() async {
    try {
      await _channel.invokeMethod<bool>('openBatterySettings');
    } catch (_) {}
  }
}
