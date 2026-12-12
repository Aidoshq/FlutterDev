import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:http/http.dart' as http;

import '../env.dart';

class ApiException implements Exception {
  const ApiException(this.code, this.message);
  final String code, message;

  static ApiException fromStatus(int status) {
    if (status == 401) return const UnauthorizedException();
    if (status == 404) return const NotFoundException();
    if (status >= 500 && status <= 599) return ServerException(status);
    return HttpStatusException(status);
  }

  @override
  String toString() => message;
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException()
    : super('401', 'Session expired (401). Sign in again.');
}

class NotFoundException extends ApiException {
  const NotFoundException() : super('404', 'Resource is gone (404). Go back.');
}

class ServerException extends ApiException {
  ServerException(this.status)
    : super('$status', 'Server unavailable (HTTP $status). Retry.');
  final int status;
}

class HttpStatusException extends ApiException {
  HttpStatusException(this.status)
    : super('$status', 'Request failed (HTTP $status). Retry.');
  final int status;
}

class NoConnectionException extends ApiException {
  const NoConnectionException()
    : super('offline', 'Could not connect. Check your connection and retry.');
}

class RequestTimeoutException extends ApiException {
  const RequestTimeoutException()
    : super('timeout', 'Request timed out. Retry.');
}

class BadResponseException extends ApiException {
  const BadResponseException()
    : super('bad-response', 'Invalid server response. Retry.');
}

class ApiClient {
  static Future<void> Function(String token)? onUnauthorized;

  /// Shared HTTP status and JSON handling for both REST resources.
  static dynamic decodeResponse(http.Response response) {
    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw ApiException.fromStatus(status);
    }
    if (status == 204) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      developer.log('Invalid JSON in response body', name: 'api');
      throw const BadResponseException();
    }
  }

  static Future<dynamic> request(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request(method, Uri.parse('${Env.host}$path'));
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await (() async {
        final stream = await client.send(request);
        return http.Response.fromStream(stream);
      })().timeout(const Duration(seconds: 4));
      if (response.statusCode == 401 && token != null) {
        await onUnauthorized?.call(token);
      }
      return decodeResponse(response);
    } on SocketException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const RequestTimeoutException();
    } finally {
      client.close();
    }
  }
}
