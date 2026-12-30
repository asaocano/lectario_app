import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Permiso y registro de este dispositivo en Firebase Cloud Messaging.
///
/// Se usa el ID de instalación (FID) como destino de los envíos; se activa en
/// Info.plist y AndroidManifest.xml.
///
/// Los errores solo se registran: quedarse sin notificaciones no debe
/// interrumpir al usuario.
class PushNotificationService {
  final FirebaseMessaging _messaging;
  StreamSubscription<String>? _idSubscription;

  PushNotificationService({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  /// Pide permiso al usuario y registra el dispositivo.
  Future<void> register() async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // iOS no muestra avisos con la app abierta si no se le pide
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // El ID llega por el stream: hay que escucharlo antes de registrar
      _idSubscription ??= _messaging.onRegistered.listen(_onRegistered);
      await _messaging.register();
    } catch (e) {
      debugPrint('No se pudieron activar las notificaciones: $e');
    }
  }

  // TODO: enviar el ID a la API para poder notificar a este usuario
  void _onRegistered(String installationId) {
    if (kDebugMode) debugPrint('FID para notificaciones: $installationId');
  }

  void dispose() => _idSubscription?.cancel();
}
