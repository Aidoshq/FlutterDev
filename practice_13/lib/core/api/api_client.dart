import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../storage/secure_store.dart';
import 'api_exception.dart';

export 'api_exception.dart';

class ApiClient {
  final http.Client client;
  final SecureStore store;

  ApiClient(this.client, this.store);

  factory ApiClient.withDefaultClient(SecureStore store) {
    return ApiClient(http.Client(), store);
  }

  Future<dynamic> get(String path) => _send(path);

  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send(path, body: body);

  Future<dynamic> _send(String path, {Map<String, dynamic>? body}) async {
    final token = await store.readToken();

    try {
      final uri = Uri.https('jsonplaceholder.typicode.com', path);

      final headers = {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
      };

      final response =
          await (body == null
                  ? client.get(uri, headers: headers)
                  : client.post(uri, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 10));

      if (response.statusCode == 404) {
        throw const NotFoundException();
      }

      if (response.statusCode >= 500) {
        throw const ServerException();
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BadResponseException('Unexpected status: ${response.statusCode}');
      }

      return jsonDecode(response.body);
    } on SocketException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on FormatException {
      throw const BadResponseException('Invalid server response');
    }
  }
}
