import 'package:lectario_app/domain/entities/register_form.dart';

abstract class AuthRepository {
  /// Inicia sesión con correo o slug y devuelve el JWT emitido por la API.
  Future<String> login(String identifier, String password);

  /// Valida el JWT contra la API y devuelve uno renovado (lanza [UnauthorizedException] si no es válido o expiró).
  Future<String> refreshToken(String token);

  Future<void> register(RegisterForm registerForm);
  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(String slug);
}