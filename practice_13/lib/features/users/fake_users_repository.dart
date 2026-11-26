import 'user.dart';
import 'users_repository.dart';

class FakeUsersRepository implements UsersRepository {
  final bool shouldFail;
  final bool fromCache;

  FakeUsersRepository({this.shouldFail = false, this.fromCache = false});

  @override
  Future<({List<User> items, bool fromCache})> getAll() async {
    if (shouldFail) {
      throw Exception('Fake network error');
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
}
