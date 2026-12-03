sealed class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class NoConnectionException extends ApiException {
  const NoConnectionException() : super('No internet connection');
}

class NotFoundException extends ApiException {
  const NotFoundException() : super('Not found');
}

class ServerException extends ApiException {
  const ServerException() : super('Server error');
}

class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}
