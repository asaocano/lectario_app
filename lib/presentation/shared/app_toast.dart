import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lectario_app/config/theme/app_theme.dart';

/// Llave del widget que envuelve toda la app dentro de un [Overlay] propio
/// (ver `builder` en main.dart). Su contexto siempre tiene un Overlay como
/// ancestro y no se desmonta al navegar, así que los toasts pueden mostrarse
/// sin depender del `BuildContext` de una pantalla.
///
/// No sirve el contexto del Navigator: queda por encima de su propio Overlay
/// y FToast no lo encuentra.
final GlobalKey toastHostKey = GlobalKey();

/// Envuelve [child] (el Navigator de la app) para habilitar [AppToast].
Widget toastHost(Widget child) {
  return Overlay(
    initialEntries: [
      OverlayEntry(
        builder: (_) => Builder(key: toastHostKey, builder: (_) => child),
      ),
    ],
  );
}

enum ToastType { success, error, warning, info }

/// Toasts con estilo según el tipo de mensaje.
///
/// Uso: `AppToast.error('Credenciales incorrectas');`
class AppToast {
  AppToast._();

  static void success(String message) => show(message, ToastType.success);
  static void error(String message) => show(message, ToastType.error);
  static void warning(String message) => show(message, ToastType.warning);
  static void info(String message) => show(message, ToastType.info);

  static void show(String message, ToastType type) {
    final overlayContext = toastHostKey.currentContext;
    if (overlayContext == null) return;

    final style = _ToastStyle.of(type);
    final fToast = FToast().init(overlayContext);

    // Evita que se acumulen toasts si se disparan varios seguidos
    fToast.removeQueuedCustomToasts();

    fToast.showToast(
      gravity: ToastGravity.BOTTOM,
      toastDuration: Duration(seconds: type == ToastType.error ? 4 : 3),
      child: _ToastCard(message: message, style: style),
    );
  }
}

class _ToastStyle {
  final Color background;
  final Color foreground;
  final IconData icon;

  const _ToastStyle(this.background, this.foreground, this.icon);

  factory _ToastStyle.of(ToastType type) => switch (type) {
    ToastType.success => const _ToastStyle(
      Color(0xFF2E7D32),
      Colors.white,
      Icons.check_circle_outline_rounded,
    ),
    ToastType.error => const _ToastStyle(
      Color(0xFFC62828),
      Colors.white,
      Icons.error_outline_rounded,
    ),
    ToastType.warning => const _ToastStyle(
      Color(0xFFF9A825),
      Colors.black87,
      Icons.warning_amber_rounded,
    ),
    ToastType.info => const _ToastStyle(
      AppTheme.green,
      Colors.white,
      Icons.info_outline_rounded,
    ),
  };
}

class _ToastCard extends StatelessWidget {
  final String message;
  final _ToastStyle style;

  const _ToastCard({required this.message, required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, color: style.foreground),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              message,
              style: TextStyle(
                color: style.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
