import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:riverpod/legacy.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/datasources/auth/auth_datasource.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service.dart';
import 'package:lectario_app/presentation/providers/localInfo/key_value_storage_service_provider.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

// Tipo explícito en la variable: rompe el ciclo de inferencia authProvider -> dioProvider
final StateNotifierProvider<AuthNotifier, AuthState> authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
      final keyValueStorageService = ref.watch(keyValueStorageServiceProvider);
      final authDatasource = ref.watch(authDatasourceProvider);
      return AuthNotifier(
        keyValueStorageService: keyValueStorageService,
        authDatasource: authDatasource,
      );
    });

/// Solo el estado de autenticación (sin token ni mensajes de error): los
/// providers que dependen de la sesión se reconstruyen únicamente cuando cambia.
final Provider<AuthStatus> authStatusProvider = Provider<AuthStatus>(
  (ref) => ref.watch(authProvider).authStatus,
);

class AuthNotifier extends StateNotifier<AuthState> {
  /// Clave con la que se guarda el JWT en el almacenamiento local
  static const tokenKey = 'session_token';

  final KeyValueStorageService keyValueStorageService;
  final AuthDatasource authDatasource;

  AuthNotifier({
    required this.keyValueStorageService,
    required this.authDatasource,
  }) : super(AuthState()) {
    checkAuthStatus();
  }

  /// Revisa si hay un JWT guardado y si sigue vigente al iniciar la app.
  ///
  /// 1. Sin token o con `exp` vencido (revisado localmente) -> sin sesión.
  /// 2. Con token aparentemente vigente, la API lo valida (firma y expiración)
  ///    y devuelve uno renovado que reemplaza al guardado.
  ///    - 401: token inválido o expirado -> se cierra la sesión.
  ///    - Sin conexión / error del servidor: se conserva la sesión mientras
  ///      el `exp` local siga vigente, para poder usar la app sin red.
  Future<void> checkAuthStatus() async {
    try {
      final token = await keyValueStorageService.getValue<String>(tokenKey);

      if (token == null || token.isEmpty || _isExpired(token)) {
        await logout();
        return;
      }

      var activeToken = token;
      try {
        // La API valida el token y entrega uno nuevo (sesión deslizante de 24 h)
        activeToken = await authDatasource.refreshToken(token);
        await keyValueStorageService.setKeyValue<String>(tokenKey, activeToken);
      } on UnauthorizedException {
        await logout();
        return;
      } on AppException {
        // Sin red o servidor caído: se confía en el exp local ya verificado
      }

      state = state.copyWith(
        authStatus: AuthStatus.authenticated,
        token: activeToken,
      );
    } catch (e) {
      await logout();
    }
  }

  /// Inicia sesión contra la API, guarda el JWT y autentica al usuario
  Future<void> login(String identifier, String password) async {
    try {
      final token = await authDatasource.login(identifier, password);

      await keyValueStorageService.setKeyValue<String>(tokenKey, token);

      state = state.copyWith(
        authStatus: AuthStatus.authenticated,
        token: token,
        errorMessage: null,
      );
    } on UnauthorizedException {
      await logout(errorMessage: 'Usuario o contraseña incorrectos');
    } on NetworkException {
      await logout(errorMessage: 'No hay conexión con el servidor');
    } catch (e) {
      await logout(errorMessage: 'Ocurrió un error al iniciar sesión');
    }
  }

  /// Indica si el claim `exp` del JWT ya pasó. Un token ilegible se considera vencido.
  bool _isExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final payload =
          jsonDecode(
                utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
              )
              as Map<String, dynamic>;
      final exp = payload['exp'];
      if (exp is! num) return true;
      return DateTime.now().millisecondsSinceEpoch >= exp * 1000;
    } catch (_) {
      return true;
    }
  }

  /// Cierra sesión eliminando la clave guardada
  Future<void> logout({String? errorMessage}) async {
    await keyValueStorageService.removeKey('session_token');

    // Se crea un estado nuevo: copyWith no permite poner el token en null
    state = AuthState(
      authStatus: AuthStatus.unauthenticated,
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
