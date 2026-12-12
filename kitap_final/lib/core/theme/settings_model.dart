import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsModel extends ChangeNotifier {
  SettingsModel(this._preferences, {required bool darkMode})
    : _darkMode = darkMode;
  static const _key = 'kitap.settings.darkMode';
  final SharedPreferencesAsync _preferences;
  bool _darkMode;
  bool _saving = false;
  bool get darkMode => _darkMode;
  bool get saving => _saving;
  ThemeMode get themeMode => darkMode ? ThemeMode.dark : ThemeMode.light;

  static Future<SettingsModel> load() async {
    final prefs = SharedPreferencesAsync();
    return SettingsModel(prefs, darkMode: await prefs.getBool(_key) ?? false);
  }

  Future<void> setDarkMode(bool value) async {
    if (_saving || value == _darkMode) return;
    _saving = true;
    notifyListeners();
    try {
      await _preferences.setBool(_key, value);
      _darkMode = value;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
