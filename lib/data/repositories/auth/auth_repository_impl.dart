import 'package:lectario_app/domain/entities/user_profile.dart';

import 'package:lectario_app/domain/datasources/auth/auth_datasource.dart';
import 'package:lectario_app/domain/entities/register_form.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';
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
  Future<void> forgotPassword(String email) {
    return authDatasource.forgotPassword(email);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) {
    return authDatasource.resetPassword(
      email: email,
      code: code,
      password: password,
    );
  }

  @override
  Future<UserProfile> getProfile() {
    return authDatasource.getProfile();
  }

  @override
  Future<PendingRegistration> register(RegisterForm registerForm) {
    return authDatasource.register(registerForm);
  }

  @override
  Future<void> verifyEmail({required int userId, required String code}) {
    return authDatasource.verifyEmail(userId: userId, code: code);
  }

  @override
  Future<void> resendVerification(int userId) {
    return authDatasource.resendVerification(userId);
  }

  @override
  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(String slug) {
    return authDatasource.checkSlugAvailability(slug);
  }

}