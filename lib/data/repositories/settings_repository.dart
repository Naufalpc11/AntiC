import 'package:flutter/material.dart';

import '../../domain/models/app_settings.dart';
import '../services/preferences_service.dart';

/// Single source of truth for user preferences (theme, reminder, notification sound).
class SettingsRepository extends ChangeNotifier {
  SettingsRepository({required this._preferencesService});

  final PreferencesService _preferencesService;

  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;

  AppSettings get settings => _settings;
  bool get isLoaded => _isLoaded;

  Future<void> load() async {
    _settings = await _preferencesService.load();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> update(AppSettings next) async {
    _settings = next;
    await _preferencesService.save(next);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      update(_settings.copyWith(themeMode: mode));
}
