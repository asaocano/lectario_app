import 'package:lectario_app/domain/entities/register_form.dart';

abstract class AuthRepository {
  /// Inicia sesión con correo o slug y devuelve el JWT emitido por la API.
  Future<String> login(String identifier, String password);

  /// Valida el JWT contra la API y devuelve uno renovado (lanza [UnauthorizedException] si no es válido o expiró).
  Future<String> refreshToken(String token);

  /// Envía un código de 6 dígitos al correo para restablecer la contraseña.
  Future<void> forgotPassword(String email);

  /// Cambia la contraseña usando el código recibido por correo.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  });

  Future<void> register(RegisterForm registerForm);
  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(String slug);
}