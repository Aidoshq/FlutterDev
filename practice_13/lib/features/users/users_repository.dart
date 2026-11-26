import 'user.dart';

abstract interface class UsersRepository {
  Future<({List<User> items, bool fromCache})> getAll();
}
