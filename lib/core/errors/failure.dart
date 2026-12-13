import 'package:flutter/foundation.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';

/// Resultado que devuelven los repositorios.
typedef Result<T> = Future<Either<Failure, T>>;

/// Un error ocurrido en la app, con un mensaje apto para el usuario.
class Failure implements Exception {
  /// Error original. Normalmente es una [AppException].
  final Object cause;

  const Failure(this.cause);

  /// Mensaje amigable.
  ///
  /// Cuando se sabe qué pasó (sin conexión, servidor caído o un motivo enviado
  /// por la API) se explica. Si no, se usa [fallback], que debe describir la
  /// acción que falló (ej: "No se pudo cargar tu biblioteca").
  String messageOr([String? fallback]) {
    final error = cause;
    return switch (error) {
      NetworkException() => 'No hay conexión con el servidor',
      ServerException() => 'El servidor tuvo un problema. Intenta más tarde',
      AppException(:final message?) when message.isNotEmpty => message,
      TooManyRequestsException() =>
        'Demasiados intentos. Espera un momento y vuelve a intentar',
      _ when fallback != null => fallback,
      UnauthorizedException() => 'Tu sesión no es válida. Inicia sesión',
      ForbiddenException() => 'No tienes permiso para realizar esta acción',
      NotFoundException() => 'No se encontró lo que buscabas',
      _ => 'Ocurrió un error inesperado',
    };
  }

  @override
  String toString() => 'Failure($cause)';
}

/// Ejecuta [action] y convierte cualquier error en un [Left], de modo que
/// quien llama nunca recibe una excepción.
Result<T> guard<T>(Future<T> Function() action) async {
  try {
    return Right(await action());
  } catch (error, stackTrace) {
    // El detalle técnico solo va al log; al usuario se le muestra el mensaje
    debugPrint('Error: $error\n$stackTrace');
    return Left(Failure(error));
  }
}
