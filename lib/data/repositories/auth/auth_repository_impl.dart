
import 'package:lectario_app/domain/datasources/auth/auth_datasource.dart';
import 'package:lectario_app/domain/entities/register_form.dart';
import 'package:lectario_app/domain/repositories/auth/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthDatasource authDatasource;

  AuthRepositoryImpl({required this.authDatasource});

  @override
  Future<String> login(String identifier, String password) {
    return authDatasource.login(identifier, password);
  }

  @override
  Future<String> refreshToken(String token) {
    return authDatasource.refreshToken(token);
  }

  @override
  Future<void> register(RegisterForm registerForm) {
    return authDatasource.register(registerForm);
  }

  @override
  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(String slug) {
    return authDatasource.checkSlugAvailability(slug);
  }

}