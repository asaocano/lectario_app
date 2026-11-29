import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';

/// Manejador global de errores, compartido por toda la app.
final errorHandlerProvider = Provider<ErrorHandler>((ref) => ErrorHandler());

/// Desactiva el reintento automático de Riverpod: repetiría la petición (y el
/// aviso) sin que el usuario lo pida. Las pantallas ofrecen reintentar.
Duration? noRetry(int retryCount, Object error) => null;

/// Para los `FutureProvider`: devuelve el valor de [request] o, si falla,
/// avisa al usuario y deja el provider en estado de error.
Future<T> unwrapOrReport<T>(
  ErrorHandler errorHandler,
  Future<Either<Failure, T>> request, {
  required String fallback,
}) async {
  final result = await request;
  return result.fold((failure) {
    errorHandler.report(failure, fallback: fallback);
    throw failure;
  }, (value) => value);
}
