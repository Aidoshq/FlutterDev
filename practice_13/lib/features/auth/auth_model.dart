import 'package:flutter/foundation.dart';

import '../../core/storage/secure_store.dart';

class AuthModel extends ChangeNotifier {
  final SecureStore store;

  String? _token;

  bool isLoading = false;
  String? error;

  AuthModel(this.store, this._token);

  bool get signedIn => _token != null;

  Future<void> login(String email, String password) async {
    if (isLoading) return;

    if (password.length < 8) {
      error = 'Password must contain at least 8 characters';
      notifyListeners();
      return;
    }

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      await Future.delayed(const Duration(seconds: 1));

      final token = 'tok_${email.hashCode}';

      await store.saveToken(token);

      _token = token;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await store.clear();

    _token = null;
    notifyListeners();
  }
}
