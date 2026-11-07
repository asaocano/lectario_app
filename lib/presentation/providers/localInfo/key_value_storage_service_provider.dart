import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service.dart';
import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service_impl.dart';

final keyValueStorageServiceProvider = Provider<KeyValueStorageService>((ref) {
  return KeyValueStorageServiceImpl();
});
