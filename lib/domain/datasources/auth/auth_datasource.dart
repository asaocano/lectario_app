import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/domain/entities/register_form.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';

abstract class AuthDatasource {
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

  /// Datos del usuario de la sesión actual (requiere sesión activa).
  Future<UserProfile> getProfile();

  /// Crea un preregistro y envía un código de confirmación al correo.
  Future<PendingRegistration> register(RegisterForm registerForm);

  /// Confirma el correo con el código recibido y activa la cuenta.
  Future<void> verifyEmail({required int userId, required String code});

  /// Pide un nuevo código de confirmación para un preregistro.
  Future<void> resendVerification(int userId);

  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(String slug);
}