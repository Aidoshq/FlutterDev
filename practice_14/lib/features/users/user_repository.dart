import 'dart:developer';

import '../../core/api/api_client.dart';
import 'user.dart';
import 'users_cache.dart';
import 'users_repository.dart';

class HttpUserRepository implements UserRepository {
  final ApiClient api;
  final UsersCache cache;

  HttpUserRepository(this.api, this.cache);

  User _decodeUser(dynamic data) {
    try {
      return User.fromJson(data as Map<String, dynamic>);
    } on TypeError catch (error, stack) {
      log(
        'Invalid user response',
        name: 'HttpUserRepository',
        error: error,
        stackTrace: stack,
      );

      final address = data is Map ? data['address'] : null;
      final geo = address is Map ? address['geo'] : null;

      if (geo is Map && geo['lat'] is! String) {
        throw const BadResponseException('users: lat is not a String');
      }

      throw const BadResponseException('users: invalid field type');
    } on FormatException {
      throw const BadResponseException('users: invalid data format');
    }
  }

  @override
  Future<({List<User> items, bool fromCache})> getAll() async {
    try {
      final data = await api.get('/users');

      if (data is! List) {
        throw const BadResponseException('Expected a list of users');
      }

      final users = data.map(_decodeUser).toList();

      await cache.save(users);

      return (items: users, fromCache: false);
    } on NoConnectionException {
      final saved = await cache.load();

      if (saved == null) {
        rethrow;
      }

      return (items: saved, fromCache: true);
    }
  }

  @override
  Future<User> getById(int id) async {
    final data = await api.get('/users/$id');
    return _decodeUser(data);
  }

  @override
  Future<User> create(User draft) async {
    final data = await api.post('/users', draft.toJson());
    return _decodeUser(data);
  }
}
