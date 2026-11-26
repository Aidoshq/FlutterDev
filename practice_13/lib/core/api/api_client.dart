import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../storage/secure_store.dart';

class NoConnectionException implements Exception {
  @override
  String toString() => 'No internet connection';
}

class ApiException implements Exception {
  final String message;

  ApiException(this.message);

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client client;
  final SecureStore store;

  ApiClient(this.client, this.store);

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

      if (response.statusCode != 200) {
        throw ApiException('Server error: ${response.statusCode}');
      }

      return jsonDecode(response.body);
    } on SocketException {
      throw NoConnectionException();
    } on TimeoutException {
      throw NoConnectionException();
    } on http.ClientException {
      throw NoConnectionException();
    } on FormatException {
      throw ApiException('Invalid server response');
    }
  }
}
