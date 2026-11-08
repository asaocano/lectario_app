import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/constants/environment.dart';
import 'package:lectario_app/data/datasources/auth/auth_datasource_impl.dart';
import 'package:lectario_app/presentation/providers/network/api_client_provider.dart';

// Provider que expone el datasource de autenticación
final authDatasourceProvider = Provider<AuthDatasourceImpl>((ref) {
  return AuthDatasourceImpl(
    apiClient: ref.watch(apiClientProvider(Environment.lectarioApi)),
  );
});