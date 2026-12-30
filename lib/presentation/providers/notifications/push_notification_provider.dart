import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/shared/infrastructure/services/push_notification_service.dart';

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  final service = PushNotificationService();
  ref.onDispose(service.dispose);
  return service;
});
