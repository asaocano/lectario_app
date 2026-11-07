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

      // Suponiendo que tu API responde algo como: { "isAvailable": false, "suggestedSlug": "asaocano1" }
      final data = response.data;
      return (
        isAvailable: data['isAvailable'] as bool? ?? true,
        suggestedSlug: data['suggestedSlug'] as String?,
      );
    } catch (e) {
      // Manejo de errores de red o del servidor
      rethrow;
    }
  }

  @override
  Future<void> register(RegisterForm registerForm) async {
    try {
      // 1. Validar el slug primero en el mismo flujo de registro para interrumpir si está en uso
      final slugCheck = await checkSlugAvailability(registerForm.slug);

      if (!slugCheck.isAvailable) {
        throw Exception(
          'El slug "${registerForm.slug}" ya está en uso. '
          'Te sugerimos usar ${slugCheck.suggestedSlug ?? "otro diferente"}',
        );
      }

      // 2. Si está disponible, procedemos con la petición POST de registro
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
    } catch (e) {
      // Propagamos la excepción para que el Notifier la capture y la muestre en UI
      //TODO: Agregar manejador de errores para que si pasa algo, notificar al usuario
      rethrow;
    }
  }
}
