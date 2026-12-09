import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/env.dart';

class SettingsModel extends ChangeNotifier {
  final SharedPreferencesAsync _prefs;
  final ValueChanged<String>? onHostChanged;
  bool dark;
  String? city;
  String apiHost;

  SettingsModel(
    this._prefs, {
    required this.dark,
    required this.city,
    this.apiHost = Env.host,
    this.onHostChanged,
  });

  Future<void> setDark(bool value) async {
    dark = value;
    notifyListeners();
    await _prefs.setBool('darkMode', value);
  }

  Future<void> setCity(String? value) async {
    city = value;
    notifyListeners();
    if (value == null) {
      await _prefs.remove('cityFilter');
    } else {
      await _prefs.setString('cityFilter', value);
    }
  }

  Future<void> setApiHost(String value) async {
    if (!kDebugMode) return;
    apiHost = value;
    onHostChanged?.call(value);
    notifyListeners();
    if (value == Env.host) {
      await _prefs.remove('developerApiHost');
    } else {
      await _prefs.setString('developerApiHost', value);
    }
  }
}
