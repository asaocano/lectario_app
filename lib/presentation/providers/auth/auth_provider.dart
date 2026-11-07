import 'package:riverpod/legacy.dart';
import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service.dart';
import 'package:lectario_app/presentation/providers/localInfo/key_value_storage_service_provider.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final keyValueStorageService = ref.watch(keyValueStorageServiceProvider);
  return AuthNotifier(keyValueStorageService: keyValueStorageService);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final KeyValueStorageService keyValueStorageService;

  AuthNotifier({required this.keyValueStorageService}) : super(AuthState()) {
    checkAuthStatus();
  }

  /// Revisa automáticamente si hay un token guardado al iniciar la app
  Future<void> checkAuthStatus() async {
    try {
      final token = await keyValueStorageService.getValue<String>('session_token');

      if (token == null || token.isEmpty) {
        state = state.copyWith(authStatus: AuthStatus.unauthenticated);
        return;
      }

      state = state.copyWith(
        authStatus: AuthStatus.authenticated,
        token: token,
      );
    } catch (e) {
      logout();
    }
  }

  /// Realiza el login, guarda el token y autentica al usuario
  Future<void> login(String identifier, String password) async {
    try {
      // TODO: Petición POST a tu backend para iniciar sesión
      // final response = await apiClient.post('/users/login', null, { 'identifier': identifier, 'password': password });
      // final token = response.data['token'];

      await Future.delayed(const Duration(seconds: 1)); // Simulación de red
      const token = 'fake_jwt_token_12345'; // Token obtenido del backend

      // Guardar el token usando
      await keyValueStorageService.setKeyValue<String>('session_token', token);

      state = state.copyWith(
        authStatus: AuthStatus.authenticated,
        token: token,
        errorMessage: null,
      );
    } catch (e) {
      logout(errorMessage: 'Credenciales incorrectas o error de conexión');
    }
  }

  /// Cierra sesión eliminando la clave guardada
  Future<void> logout({String? errorMessage}) async {
    await keyValueStorageService.removeKey('session_token');

    state = state.copyWith(
      authStatus: AuthStatus.unauthenticated,
      token: null,
      errorMessage: errorMessage,
    );
  }
}

class AuthState {
  final AuthStatus authStatus;
  final String? token;
  final String? errorMessage;

  AuthState({
    this.authStatus = AuthStatus.checking,
    this.token,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? authStatus,
    String? token,
    String? errorMessage,
  }) {
    return AuthState(
      authStatus: authStatus ?? this.authStatus,
      token: token ?? this.token,
      errorMessage: errorMessage,
    );
  }
}