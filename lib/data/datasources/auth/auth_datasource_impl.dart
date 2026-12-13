import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/domain/datasources/auth/auth_datasource.dart';
import 'package:lectario_app/domain/entities/register_form.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';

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
  Future<UserProfile> getProfile() async {
    final response = await apiClient.get('users/profile');
    final user = response.data['user'] as Map<String, dynamic>;

    return UserProfile(
      id: user['id'] as int,
      firstName: user['firstName'] as String? ?? '',
      lastName: user['lastName'] as String? ?? '',
      email: user['email'] as String? ?? '',
      slug: user['slug'] as String? ?? '',
      createdAt: DateTime.tryParse('${user['createdAt']}')?.toLocal(),
    );
  }

  @override
  Future<PendingRegistration> register(RegisterForm registerForm) async {
    // 1. Validar el slug primero para interrumpir el registro si está en uso
    final slugCheck = await checkSlugAvailability(registerForm.slug);

    if (!slugCheck.isAvailable) {
      throw SlugTakenException(
        'El slug "${registerForm.slug}" ya está en uso. '
        'Te sugerimos usar ${slugCheck.suggestedSlug ?? "otro diferente"}',
      );
    }

    // 2. Si está disponible, se envía el registro. Los errores (AppException)
    // se propagan y RegisterFormNotifier.onSubmit los convierte en mensajes.
    final response = await apiClient.post(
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

    final data = response.data;
    final userId = data['userId'] as int?;
    if (userId == null) throw const UnknownException();

    return PendingRegistration(
      userId: userId,
      email: data['email'] as String? ?? registerForm.email,
      codeSent: data['codeSent'] as bool? ?? true,
      retryAfterSeconds: data['retryAfterSeconds'] as int? ?? 0,
    );
  }

  @override
  Future<void> verifyEmail({required int userId, required String code}) async {
    await apiClient.post(
      'users/verify-email',
      body: {'userId': userId, 'code': code},
    );
  }

  @override
  Future<void> resendVerification(int userId) async {
    await apiClient.post('users/resend-verification', body: {'userId': userId});
  }
}
