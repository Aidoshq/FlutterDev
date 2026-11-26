import 'package:flutter/foundation.dart';

import 'user.dart';
import 'users_repository.dart';

class UsersModel extends ChangeNotifier {
  final UsersRepository repository;

  UsersModel(this.repository);

  List<User> users = [];

  bool isLoading = false;
  bool fromCache = false;

  String? error;

  Future<void> load() async {
    if (isLoading) return;

    isLoading = true;
    error = null;

    notifyListeners();

    try {
      final result = await repository.getAll();

      users = result.items;
      fromCache = result.fromCache;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<String> get cities {
    return users.map((user) => user.city).toSet().toList()..sort();
  }

  List<User> filteredUsers(String? city) {
    if (city == null) return users;

    return users.where((user) => user.city == city).toList();
  }
}
