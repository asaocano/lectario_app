import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/domain/datasources/auth/auth_datasource.dart';
import 'package:lectario_app/domain/entities/register_form.dart';

class AuthDatasourceImpl implements AuthDatasource {
  final ApiClient apiClient;

  AuthDatasourceImpl({required this.apiClient});

  /// Método adicional para revisar la disponibilidad del slug antes del registro.
  /// Retorna un mapa con la disponibilidad y un posible 'suggestedSlug' si ya está en uso.
  @override
  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(
    String slug,
  ) async {
    try {
      final response = await apiClient.get('users/checkSlug/$slug');

      // La API responde: { "available": false, "suggestedSlug": "asaocano-1" }
      final data = response.data;
      return (
        isAvailable: data['available'] as bool? ?? true,
        suggestedSlug: data['suggestedSlug'] as String?,
      );
    } catch (e) {
      // Manejo de errores de red o del servidor
      rethrow;
    }
  }

  @override
  Future<String> login(String identifier, String password) async {
    final response = await apiClient.post(
      'users/login',
      body: {'identifier': identifier, 'password': password},
    );

    final token = response.data['token'] as String?;
    if (token == null || token.isEmpty) throw const UnknownException();
    return token;
  }

  /// Valida el JWT con la API (firma y vigencia) y devuelve uno renovado.
  /// Lanza [UnauthorizedException] si el token no es válido o ya expiró.
  @override
  Future<String> refreshToken(String token) async {
    final response = await apiClient.post(
      'users/refresh',
      headers: {'Authorization': 'Bearer $token'},
    );

    final newToken = response.data['token'] as String?;
    if (newToken == null || newToken.isEmpty) throw const UnknownException();
    return newToken;
  }

  @override
  Future<void> forgotPassword(String email) async {
    await apiClient.post('users/forgot-password', body: {'email': email});
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    await apiClient.post(
      'users/reset-password',
      body: {'email': email, 'code': code, 'password': password},
    );
  }

  @override
  Future<void> register(RegisterForm registerForm) async {
    // 1. Validar el slug primero para interrumpir el registro si está en uso
    final slugCheck = await checkSlugAvailability(registerForm.slug);

    if (!slugCheck.isAvailable) {
      throw Exception(
        'El slug "${registerForm.slug}" ya está en uso. '
        'Te sugerimos usar ${slugCheck.suggestedSlug ?? "otro diferente"}',
      );
    }

    // 2. Si está disponible, se envía el registro. Los errores (AppException)
    // se propagan y RegisterFormNotifier.onSubmit los convierte en mensajes.
    await apiClient.post(
      'users/register',
      body: {
        'firstName': registerForm.firstName,
        'lastName': registerForm.lastName,
        'email': registerForm.email,
        'password': registerForm.password,
        'slug': registerForm.slug,
        'birthDate': registerForm.birthDate,
      },
    );
  }
}
