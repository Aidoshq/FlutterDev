import '../../core/api/api_exception.dart';
import 'user.dart';
import 'users_repository.dart';

class FakeUserRepository implements UserRepository {
  final bool shouldFail;
  final bool fromCache;

  FakeUserRepository({this.shouldFail = false, this.fromCache = false});

  @override
  Future<({List<User> items, bool fromCache})> getAll() async {
    if (shouldFail) {
      throw const NoConnectionException();
    }

    return (
      items: const [
        User(
          id: 1,
          name: 'Aruzhan',
          email: 'aruzhan@example.com',
          phone: '87011234567',
          website: 'example.com',
          city: 'Almaty',
        ),
        User(
          id: 2,
          name: 'Dias',
          email: 'dias@example.com',
          phone: '87021234567',
          website: 'example.com',
          city: 'Astana',
        ),
        User(
          id: 3,
          name: 'Amina',
          email: 'amina@example.com',
          phone: '87031234567',
          website: 'example.com',
          city: 'Almaty',
        ),
      ],
      fromCache: fromCache,
    );
  }

  @override
  Future<User> getById(int id) async {
    final result = await getAll();

    for (final user in result.items) {
      if (user.id == id) return user;
    }

    throw const NotFoundException();
  }

  @override
  Future<User> create(User draft) async {
    if (shouldFail) {
      throw const NoConnectionException();
    }
    return draft;
  }
}
