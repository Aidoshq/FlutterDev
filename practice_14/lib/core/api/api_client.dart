import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../env.dart';
import '../storage/secure_store.dart';
import 'api_exception.dart';

export 'api_exception.dart';

class ApiClient {
  final http.Client client;
  final SecureStore store;
  String host;

  ApiClient(this.client, this.store, {this.host = Env.host});

  factory ApiClient.withDefaultClient(
    SecureStore store, {
    String host = Env.host,
  }) {
    return ApiClient(http.Client(), store, host: host);
  }

  Future<dynamic> get(String path) => _send(path);

  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send(path, body: body);

  Future<dynamic> _send(String path, {Map<String, dynamic>? body}) async {
    final activeHost = host;
    final token = await store.readToken();
    try {
      final uri = Uri.https(activeHost, path);
      final headers = {
        'Accept': 'application/json',
        if (token != null && activeHost == Env.host)
          'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
      };
      final response =
          await (body == null
                  ? client.get(uri, headers: headers)
                  : client.post(uri, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 10));
      if (kDebugMode) {
        debugPrint('API ${response.statusCode} $path');
      }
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
