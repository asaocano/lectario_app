import 'dart:async';

import 'package:flutter/material.dart';

/// Imagen de internet (portada o foto de autor) tolerante a fallos.
///
/// Los servidores de portadas a veces cortan la conexión: la descarga se
/// reintenta y, si sigue fallando o no hay [url], se muestra un icono.
class RemoteImage extends StatefulWidget {
  static const int maxRetries = 2;

  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Map<String, String>? headers;
  final IconData fallbackIcon;

  /// Lo que se ve mientras descarga. Por defecto, la animación del libro.
  final Widget? loading;

  const RemoteImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.headers,
    this.fallbackIcon = Icons.book,
    this.loading,
  });

  @override
  State<RemoteImage> createState() => _RemoteImageState();
}

class _RemoteImageState extends State<RemoteImage> {
  int _attempt = 0;
  Timer? _retry;

  @override
  void didUpdateWidget(RemoteImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _retry?.cancel();
      _retry = null;
      _attempt = 0;
    }
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  void _scheduleRetry(String url) {
    // Cada intento espera un poco más que el anterior
    _retry ??= Timer(Duration(seconds: _attempt + 1), () async {
      // Se descarta la descarga fallida para que vuelva a pedirse
      await NetworkImage(url, headers: widget.headers).evict();
      if (!mounted || widget.url != url) return;
      setState(() {
        _retry = null;
        _attempt++;
      });
    });
  }

  Widget _sized(Widget child) =>
      SizedBox(width: widget.width, height: widget.height, child: child);

  Widget _loading() => _sized(
    widget.loading ?? Image.asset('assets/loaders/book.gif', fit: widget.fit),
  );

  Widget _fallback() {
    final placeholder = _sized(
      ColoredBox(
        color: Colors.grey.withAlpha(50),
        child: Center(child: Icon(widget.fallbackIcon, color: Colors.grey)),
      ),
    );
    // Sin ancho propio, con solo el alto fijado, quedaría una tira de 1 px:
    // se le da la proporción de una portada.
    if (widget.width != null) return placeholder;
    return LayoutBuilder(
      builder: (_, constraints) => constraints.hasTightHeight
          ? AspectRatio(aspectRatio: 2 / 3, child: placeholder)
          : placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.url;
    if (url == null || url.isEmpty) return _fallback();

    return Image.network(
      url,
      key: ValueKey('$url#$_attempt'),
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      headers: widget.headers,
      frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
          wasSynchronouslyLoaded || frame != null ? child : _loading(),
      errorBuilder: (_, _, _) {
        if (_attempt >= RemoteImage.maxRetries) return _fallback();
        _scheduleRetry(url);
        return _loading();
      },
    );
  }
}
