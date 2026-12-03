import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:practice_12/core/api/api_client.dart';
import 'package:practice_12/core/storage/secure_store.dart';
import 'package:practice_12/features/users/user_repository.dart';
import 'package:practice_12/features/users/users_cache.dart';
import 'package:practice_12/features/users/users_model.dart';

class FakeSecureStore extends SecureStore {
  @override
  Future<String?> readToken() async => null;
}

HttpUserRepository createRepository() {
  final client = MockClient((request) async {
    return http.Response(
      jsonEncode([
        {
          'id': 1,
          'name': 'Test User',
          'email': 'test@example.com',
          'phone': '123456789',
          'website': 'example.com',
          'address': {
            'city': 'Almaty',
            'geo': {'lat': -37.3159, 'lng': '81.1496'},
          },
        },
      ]),
      200,
    );
  });

  return HttpUserRepository(ApiClient(client, FakeSecureStore()), UsersCache());
}

void main() {
  test('Repository maps invalid latitude to BadResponseException', () async {
    final repository = createRepository();

    await expectLater(
      repository.getAll(),
      throwsA(isA<BadResponseException>()),
    );
  });

  test('UsersModel handles invalid latitude without crashing', () async {
    final model = UsersModel(createRepository());
    addTearDown(model.dispose);

    await model.load();

    expect(model.error, 'users: lat is not a String');
    expect(model.isLoading, false);
  });
}
