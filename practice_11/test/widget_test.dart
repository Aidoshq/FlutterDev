import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:users_api/main.dart';
import 'package:users_api/features/users/user.dart';
import 'package:users_api/features/users/user_repository.dart';
import 'package:users_api/core/api/api_exception.dart';

void main() {
  test('User JSON round trip and nullable website', () {
    final map = jsonDecode(sample) as Map<String, dynamic>;
    final u = User.fromJson(map);
    expect(u.address.geo.lat, -37.3159);
    expect(User.fromJson(u.toJson()), u);
    expect(User.fromJson({...map}..remove('website')).website, isNull);
    expect(u.phoneDigits, '1770736803156442');
  });
  test('repository handles GET, 404, malformed JSON and POST', () async {
    final repo = UserRepository.withClient(
      MockClient((request) async {
        if (request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({...body, 'id': 11}), 201);
        }
        if (request.url.path.endsWith('/999')) return http.Response('{}', 404);
        if (request.url.path.endsWith('/2'))
          return http.Response('{"id":"2"}', 200);
        return http.Response('[$sample]', 200);
      }),
    );
    addTearDown(repo.close);
    expect((await repo.getAll()).single.name, 'Leanne Graham');
    await expectLater(repo.getById(999), throwsA(isA<NotFoundException>()));
    await expectLater(repo.getById(2), throwsA(isA<BadResponseException>()));
    expect(
      (await repo.create(
        User.draft(
          name: 'Test User',
          username: 'test',
          email: 'test@example.com',
        ),
      )).id,
      11,
    );
  });
}
