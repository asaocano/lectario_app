sealed class AppException implements Exception {
  final String? message;

  const AppException([this.message]);
}

class NetworkException extends AppException {
  const NetworkException([super.message]);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message]);
}

class ForbiddenException extends AppException {
  const ForbiddenException([super.message]);
}

class NotFoundException extends AppException {
  const NotFoundException([super.message]);
}

class BadRequestException extends AppException {
  const BadRequestException([super.message]);
}

class ConflictException extends AppException {
  const ConflictException([super.message]);
}

/// El nombre de usuario elegido ya pertenece a otra cuenta.
class SlugTakenException extends ConflictException {
  const SlugTakenException([super.message]);
}

class TooManyRequestsException extends AppException {
  const TooManyRequestsException([super.message]);
}

class ServerException extends AppException {
  const ServerException([super.message]);
}

class UnknownException extends AppException {
  const UnknownException([super.message]);
}
