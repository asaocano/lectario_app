import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/constants/environment.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/localInfo/key_value_storage_service_provider.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

/// Marca interna para saber que el interceptor fue quien agregó el token.
const _tokenAddedByInterceptor = 'tokenAddedByInterceptor';

/// Provider que crea y expone una instancia compartida de [Dio].
///
/// Configura el cliente HTTP con los valores utilizados por toda la
/// aplicación, incluyendo:
/// * La URL base de la API.
/// * Los tiempos de espera para conexión, envío y recepción.
/// * El tipo de respuesta esperado.
/// * Un interceptor que agrega el JWT de la sesión a las peticiones dirigidas
///   a la API de Lectario (nunca a otros destinos) y cierra
///   la sesión si la API responde 401 a una petición autenticada.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Environment.lectarioApi,
      connectTimeout: const Duration(seconds: 10),
      // La primera consulta de un libro o categoría tarda más: la API tiene que
      // reunir los datos de las fuentes externas antes de guardarlos
      receiveTimeout: const Duration(seconds: 40),
      sendTimeout: const Duration(seconds: 10),
      responseType: ResponseType.json,
    ),
  );

  final storage = ref.read(keyValueStorageServiceProvider);

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final isLectarioApi =
            Environment.lectarioApi.isNotEmpty &&
            options.path.startsWith(Environment.lectarioApi);

        // Si la petición ya trae su propio Authorization (ej: refresh) se respeta
        if (isLectarioApi && !options.headers.containsKey('Authorization')) {
          final token = await storage.getValue<String>(AuthNotifier.tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.extra[_tokenAddedByInterceptor] = true;
          }
        }
        handler.next(options);
      },
      onError: (error, handler) {
        final wasAuthenticated =
            error.requestOptions.extra[_tokenAddedByInterceptor] == true;

        // Token vencido o inválido en una petición autenticada: se cierra la sesión
        // y el redirect de go_router lleva al login
        if (wasAuthenticated && error.response?.statusCode == 401) {
          AppToast.warning('Tu sesión expiró. Inicia sesión nuevamente');
          ref.read(authProvider.notifier).logout();
        }
        handler.next(error);
      },
    ),
  );

  return dio;
});
