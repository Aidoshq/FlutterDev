import 'package:shared_preferences/shared_preferences.dart';

class AccountScope {
  static String _prefix = '';
  static String? _uid;
  static String? get uid => _uid;
  static String key(String key) => '$_prefix$key';

  static Future<void> prepare(String uid) async {
    final prefs = SharedPreferencesAsync();
    final owner = await prefs.getString('kitap.firstAccountUid');
    // Preserve the known legacy owner's data, but do not assign unowned
    // legacy data to a new account on a fresh installation.
    _prefix = owner == uid ? '' : 'account.$uid.';
    _uid = uid;
  }
}
