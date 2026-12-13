import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/repositories/auth/auth_repository.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service.dart';

class FakeStorage implements KeyValueStorageService {
  final Map<String, Object?> data = {};

  @override
  Future<T?> getValue<T>(String key) async => data[key] as T?;

  @override
  Future<bool> removeKey(String key) async {
    data.remove(key);
    return true;
  }

  @override
  Future<void> setKeyValue<T>(String key, T value) async => data[key] = value;
}

class FakeAuth implements AuthRepository {
  Object? refreshError;
  String refreshResult = 'nuevo.token.jwt';
  Object? loginError;
  String loginResult = 'login.token.jwt';
  int refreshCalls = 0;

  @override
  Result<String> refreshToken(String token) async {
    refreshCalls++;
    if (refreshError != null) return Left(Failure(refreshError!));
    return Right(refreshResult);
  }

  @override
  Result<String> login(String identifier, String password) async {
    if (loginError != null) return Left(Failure(loginError!));
    return Right(loginResult);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String jwt({required int exp}) {
  String enc(Map<String, Object> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${enc({'alg': 'HS256'})}.${enc({'id': 1, 'exp': exp})}.firma';
}

int inSeconds(int s) => DateTime.now().millisecondsSinceEpoch ~/ 1000 + s;

Future<AuthNotifier> build(FakeStorage storage, FakeAuth auth) async {
  final notifier = AuthNotifier(keyValueStorageService: storage, authRepository: auth);
  // checkAuthStatus corre en el constructor; se espera a que deje de estar "checking"
  for (var i = 0; i < 50 && notifier.state.authStatus == AuthStatus.checking; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return notifier;
}

void main() {
  late FakeStorage storage;
  late FakeAuth auth;

  setUp(() {
    storage = FakeStorage();
    auth = FakeAuth();
  });

  group('checkAuthStatus', () {
    test('sin token -> unauthenticated', () async {
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.unauthenticated);
      expect(auth.refreshCalls, 0);
    });

    test('token expirado (exp local) -> unauthenticated sin llamar a la API y lo borra', () async {
      storage.data[AuthNotifier.tokenKey] = jwt(exp: inSeconds(-60));
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.unauthenticated);
      expect(auth.refreshCalls, 0);
      expect(storage.data.containsKey(AuthNotifier.tokenKey), isFalse);
    });

    test('token ilegible -> unauthenticated', () async {
      storage.data[AuthNotifier.tokenKey] = 'esto-no-es-un-jwt';
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.unauthenticated);
    });

    test('token vigente + API ok -> authenticated y guarda el token renovado', () async {
      storage.data[AuthNotifier.tokenKey] = jwt(exp: inSeconds(3600));
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.authenticated);
      expect(n.state.token, 'nuevo.token.jwt');
      expect(storage.data[AuthNotifier.tokenKey], 'nuevo.token.jwt');
    });

    test('API responde 401 -> cierra sesión y borra el token', () async {
      storage.data[AuthNotifier.tokenKey] = jwt(exp: inSeconds(3600));
      auth.refreshError = const UnauthorizedException();
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.unauthenticated);
      expect(storage.data.containsKey(AuthNotifier.tokenKey), isFalse);
    });

    test('sin red -> conserva la sesión con el token guardado (exp vigente)', () async {
      final token = jwt(exp: inSeconds(3600));
      storage.data[AuthNotifier.tokenKey] = token;
      auth.refreshError = const NetworkException();
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.authenticated);
      expect(n.state.token, token);
    });

    test('servidor caído (500) -> conserva la sesión', () async {
      storage.data[AuthNotifier.tokenKey] = jwt(exp: inSeconds(3600));
      auth.refreshError = const ServerException();
      final n = await build(storage, auth);
      expect(n.state.authStatus, AuthStatus.authenticated);
    });
  });

  group('login', () {
    test('éxito -> guarda el token y autentica', () async {
      final n = await build(storage, auth);
      await n.login('ana', 'pass');
      expect(n.state.authStatus, AuthStatus.authenticated);
      expect(storage.data[AuthNotifier.tokenKey], 'login.token.jwt');
      expect(n.state.errorMessage, isNull);
    });

    test('401 -> mensaje de credenciales y sin token guardado', () async {
      final n = await build(storage, auth);
      auth.loginError = const UnauthorizedException();
      await n.login('ana', 'mala');
      expect(n.state.authStatus, AuthStatus.unauthenticated);
      expect(n.state.errorMessage, contains('incorrectos'));
      expect(storage.data.containsKey(AuthNotifier.tokenKey), isFalse);
    });

    test('sin red -> mensaje de conexión', () async {
      final n = await build(storage, auth);
      auth.loginError = const NetworkException();
      await n.login('ana', 'x');
      expect(n.state.errorMessage, contains('conexión'));
    });

    test('error desconocido -> mensaje genérico', () async {
      final n = await build(storage, auth);
      auth.loginError = StateError('boom');
      await n.login('ana', 'x');
      expect(n.state.authStatus, AuthStatus.unauthenticated);
      expect(n.state.errorMessage, isNotNull);
    });

    test('un login exitoso después de un error limpia el mensaje', () async {
      final n = await build(storage, auth);
      auth.loginError = const UnauthorizedException();
      await n.login('ana', 'mala');
      auth.loginError = null;
      await n.login('ana', 'buena');
      expect(n.state.errorMessage, isNull);
      expect(n.state.authStatus, AuthStatus.authenticated);
    });
  });

  test('logout borra el token y limpia el estado', () async {
    final n = await build(storage, auth);
    await n.login('ana', 'x');
    await n.logout();
    expect(n.state.authStatus, AuthStatus.unauthenticated);
    expect(n.state.token, isNull);
    expect(storage.data.containsKey(AuthNotifier.tokenKey), isFalse);
  });
}
