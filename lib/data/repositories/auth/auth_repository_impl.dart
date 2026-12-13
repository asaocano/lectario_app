import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/entities/user_profile.dart';

import 'package:lectario_app/domain/datasources/auth/auth_datasource.dart';
import 'package:lectario_app/domain/entities/register_form.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';
import 'package:lectario_app/domain/repositories/auth/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthDatasource authDatasource;

  AuthRepositoryImpl({required this.authDatasource});

  @override
  Result<String> login(String identifier, String password) {
    return guard(() => authDatasource.login(identifier, password));
  }

  @override
  Result<String> refreshToken(String token) {
    return guard(() => authDatasource.refreshToken(token));
  }

  @override
  Result<void> forgotPassword(String email) {
    return guard(() => authDatasource.forgotPassword(email));
  }

  @override
  Result<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) {
    return guard(
      () => authDatasource.resetPassword(
        email: email,
        code: code,
        password: password,
      ),
    );
  }

  @override
  Result<UserProfile> getProfile() {
    return guard(() => authDatasource.getProfile());
  }

  @override
  Result<PendingRegistration> register(RegisterForm registerForm) {
    return guard(() => authDatasource.register(registerForm));
  }

  @override
  Result<void> verifyEmail({required int userId, required String code}) {
    return guard(() => authDatasource.verifyEmail(userId: userId, code: code));
  }

  @override
  Result<void> resendVerification(int userId) {
    return guard(() => authDatasource.resendVerification(userId));
  }

  @override
  Result<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(
    String slug,
  ) {
    return guard(() => authDatasource.checkSlugAvailability(slug));
  }
}
