import 'package:lectario_app/core/exceptions/app_exception.dart';

/// Convierte cualquier error en un mensaje listo para mostrar al usuario.
/// Usa el mensaje que mandó la API cuando existe.
String errorMessageFrom(Object error, {String fallback = 'Ocurrió un error inesperado'}) {
  if (error is NetworkException) return 'No hay conexión con el servidor';
  if (error is ServerException) return 'El servidor tuvo un problema. Intenta más tarde';
  if (error is AppException) return error.message ?? fallback;
  return fallback;
}
