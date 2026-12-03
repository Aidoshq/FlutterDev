import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:practice_12/core/api/api_client.dart';
import 'package:practice_12/core/storage/secure_store.dart';
import 'package:practice_12/features/users/user_repository.dart';
import 'package:practice_12/features/users/users_cache.dart';
import 'package:practice_12/features/users/user.dart';

class TestSecureStore extends SecureStore {
  @override
  Future<String?> readToken() async => null;
}

HttpUserRepository makeRepository(MockClient client) {
  return HttpUserRepository(ApiClient(client, TestSecureStore()), UsersCache());
}

void main() {
  test('404 maps to NotFoundException', () async {
    final repo = makeRepository(
      MockClient((_) async => http.Response('{}', 404)),
    );

    await expectLater(repo.getById(99), throwsA(isA<NotFoundException>()));
  });

  test('500 maps to ServerException', () async {
    final repo = makeRepository(
      MockClient((_) async => http.Response('{}', 500)),
    );

    await expectLater(repo.getById(1), throwsA(isA<ServerException>()));
  });

  test('SocketException maps to NoConnectionException', () async {
    final repo = makeRepository(
      MockClient((_) async {
        throw const SocketException('down');
      }),
    );

    await expectLater(repo.getById(1), throwsA(isA<NoConnectionException>()));
  });

  test('getById returns a user', () async {
    final repo = makeRepository(
      MockClient((request) async {
        expect(request.url.path, '/users/1');

        return http.Response(
          jsonEncode({
            'id': 1,
            'name': 'Leanne Graham',
            'email': 'test@example.com',
            'phone': '12345678',
            'website': 'example.com',
            'address': {
              'city': 'Almaty',
              'geo': {'lat': '-37.3159', 'lng': '81.1496'},
            },
          }),
          200,
        );
      }),
    );

    final user = await repo.getById(1);

    expect(user.id, 1);
    expect(user.name, 'Leanne Graham');
    expect(user.address.geo.lat, -37.3159);
  });

  test('create sends POST and returns created user', () async {
    const draft = User(
      id: 0,
      name: 'Test User',
      email: 'test@example.com',
      phone: '12345678',
      website: 'example.com',
      city: 'Almaty',
    );

    final repo = makeRepository(
      MockClient((request) async {
        expect(request.method, 'POST');

        final data = jsonDecode(request.body) as Map<String, dynamic>;

        data['id'] = 11;

        return http.Response(jsonEncode(data), 201);
      }),
    );

    final user = await repo.create(draft);

    expect(user.id, 11);
    expect(user.name, draft.name);
  });
}
