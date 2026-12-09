import 'package:http/http.dart' as http;

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'user.dart';

class UserRepository {
  UserRepository(this._api);
  // Optional injected transport for tests; UI never imports http.
  factory UserRepository.withClient(http.Client client) =>
      UserRepository(ApiClient(client));
  final ApiClient _api;
  T _parse<T>(String path, T Function() parse) {
    try {
      return parse();
    } on TypeError catch (e) {
      throw BadResponseException('$path: $e');
    } on FormatException catch (e) {
      throw BadResponseException('$path: $e');
    }
  }

  Future<List<User>> getAll() async {
    final data = await _api.get('/users');
    return _parse(
      'users',
      () => (data as List<dynamic>)
          .map((e) => User.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<User> getById(int id) async {
    final data = await _api.get('/users/$id');
    return _parse(
      'users/$id',
      () => User.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<User> create(User draft) async {
    final body = draft.toJson()..remove('id');
    final data = await _api.post('/users', body);
    return _parse(
      'POST users',
      () => User.fromJson(data as Map<String, dynamic>),
    );
  }

  void close() => _api.close();
}
