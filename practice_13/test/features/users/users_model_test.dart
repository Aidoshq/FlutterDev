import 'package:flutter_test/flutter_test.dart';

import 'package:practice_12/features/users/users_model.dart';
import 'package:practice_12/features/users/fake_users_repository.dart';

void main() {
  test('UsersModel loads users successfully', () async {
    final model = UsersModel(FakeUsersRepository());
    addTearDown(model.dispose);

    await model.load();

    expect(model.users.length, 3);
    expect(model.isLoading, false);
    expect(model.error, isNull);
  });

  test('UsersModel handles repository error', () async {
    final model = UsersModel(FakeUsersRepository(shouldFail: true));
    addTearDown(model.dispose);

    await model.load();

    expect(model.error, isNotNull);
    expect(model.isLoading, false);
    expect(model.users, isEmpty);
  });

  test('UsersModel detects cached data', () async {
    final model = UsersModel(FakeUsersRepository(fromCache: true));
    addTearDown(model.dispose);

    await model.load();

    expect(model.fromCache, true);
    expect(model.users.length, 3);
  });

  test('UsersModel filters users by city', () async {
    final model = UsersModel(FakeUsersRepository());
    addTearDown(model.dispose);

    await model.load();

    final filtered = model.filteredUsers('Almaty');

    expect(filtered.length, 2);
    expect(filtered.every((user) => user.city == 'Almaty'), true);
  });

  test('UsersModel returns unique sorted cities', () async {
    final model = UsersModel(FakeUsersRepository());
    addTearDown(model.dispose);

    await model.load();

    expect(model.cities, ['Almaty', 'Astana']);
  });
}
