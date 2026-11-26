import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:practice_12/core/api/api_client.dart';
import 'package:practice_12/core/storage/secure_store.dart';

class FakeSecureStore extends SecureStore {
  @override
  Future<String?> readToken() async => 'test-token';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('API returns valid JSON', () async {
    final client = MockClient((request) async {
      return http.Response('[{"id":1,"name":"Aruzhan"}]', 200);
    });

    final api = ApiClient(client, FakeSecureStore());

    final result = await api.get('/users');

    expect(result, isA<List>());
    expect(result[0]['name'], 'Aruzhan');
  });

  test('API sends authorization header', () async {
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer test-token');

      return http.Response('[]', 200);
    });

    final api = ApiClient(client, FakeSecureStore());

    await api.get('/users');
  });

  test('API handles server error', () async {
    final client = MockClient((request) async {
      return http.Response('Server error', 500);
    });

    final api = ApiClient(client, FakeSecureStore());

    await expectLater(api.get('/users'), throwsA(isA<ApiException>()));
  });

  test('API handles invalid JSON', () async {
    final client = MockClient((request) async {
      return http.Response('Invalid JSON', 200);
    });

    final api = ApiClient(client, FakeSecureStore());

    await expectLater(api.get('/users'), throwsA(isA<ApiException>()));
  });

  test('API handles no internet connection', () async {
    final client = MockClient((request) async {
      throw http.ClientException('No connection');
    });

    final api = ApiClient(client, FakeSecureStore());

    await expectLater(api.get('/users'), throwsA(isA<NoConnectionException>()));
  });
}
