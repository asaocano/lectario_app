import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/constants/environment.dart';
import 'package:lectario_app/data/datasources/auth/auth_datasource_impl.dart';
import 'package:lectario_app/data/repositories/auth/auth_repository_impl.dart';
import 'package:lectario_app/domain/repositories/auth/auth_repository.dart';
import 'package:lectario_app/presentation/providers/network/api_client_provider.dart';

// Provider que expone el repositorio de autenticación
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    authDatasource: AuthDatasourceImpl(
      apiClient: ref.watch(apiClientProvider(Environment.lectarioApi)),
    ),
  );
});
