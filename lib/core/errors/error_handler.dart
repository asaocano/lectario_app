import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

typedef ShowToast = void Function(String message, ToastType type);

/// Punto único donde los errores de la app se comunican al usuario.
class ErrorHandler {
  /// Tiempo durante el cual no se repite un mismo mensaje. Sin conexión fallan
  /// muchas peticiones a la vez y basta con avisar una sola vez.
  static const repeatWindow = Duration(seconds: 4);

  final ShowToast _showToast;
  final DateTime Function() _now;

  String? _lastMessage;
  DateTime? _lastShownAt;

  ErrorHandler({ShowToast showToast = AppToast.show, DateTime Function()? now})
    : _showToast = showToast,
      _now = now ?? DateTime.now;

  /// Muestra en un toast el motivo de [failure].
  ///
  /// Los 401 se omiten: el interceptor de Dio ya avisa que la sesión expiró y
  /// la cierra.
  void report(Failure failure, {String? fallback}) {
    if (failure.cause is UnauthorizedException) return;

    _show(
      failure.messageOr(fallback),
      failure.cause is TooManyRequestsException
          ? ToastType.warning
          : ToastType.error,
    );
  }

  /// Captura los errores que nadie atendió (de la interfaz o asíncronos).
  void installGlobalHandlers() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);

      // Los avisos de maquetación e imágenes no afectan lo que hace el usuario
      const ignored = ['rendering library', 'image resource service'];
      if (details.silent || ignored.contains(details.library)) return;

      _reportUncaught(details.exception);
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      debugPrint('Error no controlado: $error\n$stackTrace');
      _reportUncaught(error);
      return true;
    };
  }

  void _reportUncaught(Object error) {
    // El error pudo ocurrir mientras se construía la pantalla, cuando todavía
    // no se puede insertar el toast: se espera a que termine el frame
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => report(Failure(error)))
      ..ensureVisualUpdate();
  }

  void _show(String message, ToastType type) {
    final now = _now();
    final last = _lastShownAt;
    if (message == _lastMessage &&
        last != null &&
        now.difference(last) < repeatWindow) {
      return;
    }
    _lastMessage = message;
    _lastShownAt = now;

    try {
      _showToast(message, type);
    } catch (e) {
      // Avisar de un error nunca debe provocar otro
      debugPrint('No se pudo mostrar el toast: $e');
    }
  }
}
