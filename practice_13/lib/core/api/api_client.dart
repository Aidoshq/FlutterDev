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

  Future<dynamic> get(String path) async {
    final token = await store.readToken();

    try {
      final response = await client
          .get(
            Uri.https('jsonplaceholder.typicode.com', path),
            headers: {
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 404) {
        throw const NotFoundException();
      }

      if (response.statusCode >= 500) {
        throw const ServerException();
      }

      if (response.statusCode != 200) {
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
