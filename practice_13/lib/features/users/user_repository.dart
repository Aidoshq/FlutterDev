import '../../core/api/api_client.dart';
import 'user.dart';
import 'users_cache.dart';
import 'users_repository.dart';

class UserRepository implements UsersRepository {
  final ApiClient api;
  final UsersCache cache;

  UserRepository(this.api, this.cache);

  @override
  Future<({List<User> items, bool fromCache})> getAll() async {
    try {
      final data = await api.get('/users') as List;

      final users = data
          .map((item) => User.fromJson(item as Map<String, dynamic>))
          .toList();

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
}
