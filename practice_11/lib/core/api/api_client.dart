import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_exception.dart';

class ApiClient {
  ApiClient(this._client, {this.host = 'jsonplaceholder.typicode.com'});
  factory ApiClient.live({String host = 'jsonplaceholder.typicode.com'}) =>
      ApiClient(http.Client(), host: host);
  final http.Client _client;
  final String host;
  Map<String, String> get _headers => {'Accept': 'application/json'};
  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      final response = await call().timeout(const Duration(seconds: 10));
      if (kDebugMode)
        dev.log(
          '${response.request?.method} ${response.request?.url} ${response.statusCode}',
          name: 'api',
        );
      return response;
    } on SocketException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    }
  }

  void _check(http.Response r, int expected) {
    if (r.statusCode == 401) throw const UnauthorizedException();
    if (r.statusCode == 404) throw const NotFoundException();
    if (r.statusCode >= 500) throw ServerException(r.statusCode);
    if (r.statusCode != expected)
      throw BadResponseException('HTTP ${r.statusCode}, expected $expected');
  }

  dynamic _decode(http.Response r) {
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException catch (e) {
      throw BadResponseException(e.message);
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final r = await _send(
      () => _client.get(Uri.https(host, path, query), headers: _headers),
    );
    _check(r, 200);
    return _decode(r);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final r = await _send(
      () => _client.post(
        Uri.https(host, path),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
    );
    _check(r, 201);
    return _decode(r);
  }

  void close() => _client.close();
}
