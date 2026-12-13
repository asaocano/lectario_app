import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:riverpod/legacy.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/repositories/auth/auth_repository.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service.dart';
import 'package:lectario_app/presentation/providers/localInfo/key_value_storage_service_provider.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

// Tipo explícito en la variable: rompe el ciclo de inferencia authProvider -> dioProvider
final StateNotifierProvider<AuthNotifier, AuthState> authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
      final keyValueStorageService = ref.watch(keyValueStorageServiceProvider);
      final authRepository = ref.watch(authRepositoryProvider);
      return AuthNotifier(
        keyValueStorageService: keyValueStorageService,
        authRepository: authRepository,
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
  final AuthRepository authRepository;

  AuthNotifier({
    required this.keyValueStorageService,
    required this.authRepository,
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

      // La API valida el token y entrega uno nuevo (sesión deslizante de 24 h)
      final refreshed = await authRepository.refreshToken(token);
      final String? activeToken = await refreshed.fold(
        (failure) async => switch (failure.cause) {
          // Sin red o servidor caído: se confía en el exp local ya verificado
          final AppException e when e is! UnauthorizedException => token,
          _ => null,
        },
        (newToken) async {
          await keyValueStorageService.setKeyValue<String>(tokenKey, newToken);
          return newToken;
        },
      );

      if (activeToken == null) {
        await logout();
        return;
      }

      state = state.copyWith(
        authStatus: AuthStatus.authenticated,
        token: activeToken,
      );
    } catch (e) {
      await logout();
    }
  }

  /// Inicia sesión contra la API, guarda el JWT y autentica al usuario.
  /// Si falla, [AuthState.errorMessage] explica el motivo.
  Future<void> login(String identifier, String password) async {
    final result = await authRepository.login(identifier, password);

    await result.fold(
      (failure) => logout(
        errorMessage: failure.cause is UnauthorizedException
            ? 'Usuario o contraseña incorrectos'
            : failure.messageOr('Ocurrió un error al iniciar sesión'),
      ),
      (token) async {
        final saved = await guard(
          () => keyValueStorageService.setKeyValue<String>(tokenKey, token),
        );

        await saved.fold(
          (_) => logout(errorMessage: 'No se pudo guardar tu sesión'),
          (_) async => state = state.copyWith(
            authStatus: AuthStatus.authenticated,
            token: token,
            errorMessage: null,
          ),
        );
      },
    );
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
