import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

void main() {
  group('guard', () {
    test('éxito -> Right con el valor', () async {
      final result = await guard(() async => 7);
      expect(result.fold((_) => 0, (v) => v), 7);
    });

    test('cualquier error (también un Error) -> Left', () async {
      final result = await guard<int>(() async => throw TypeError());
      expect(result, isA<Left<Failure, int>>());
    });
  });

  group('Failure.messageOr', () {
    test('explica la falta de conexión aunque haya fallback', () {
      expect(
        const Failure(NetworkException()).messageOr('x'),
        'No hay conexión con el servidor',
      );
    });

    test('prefiere el motivo enviado por la API', () {
      expect(
        const Failure(ConflictException('Ya existe')).messageOr('x'),
        'Ya existe',
      );
    });

    test('sin motivo conocido usa el fallback y nunca el detalle técnico', () {
      final failure = Failure(StateError('detalle interno'));
      expect(failure.messageOr('No se pudo'), 'No se pudo');
      expect(failure.messageOr(), 'Ocurrió un error inesperado');
    });
  });

  group('ErrorHandler', () {
    late List<(String, ToastType)> toasts;
    late DateTime now;
    late ErrorHandler handler;

    setUp(() {
      toasts = [];
      now = DateTime(2026);
      handler = ErrorHandler(
        showToast: (message, type) => toasts.add((message, type)),
        now: () => now,
      );
    });

    test('no repite el mismo mensaje dentro de la ventana', () {
      handler.report(const Failure(NetworkException()));
      handler.report(const Failure(NetworkException()));
      expect(toasts.length, 1);

      now = now.add(ErrorHandler.repeatWindow);
      handler.report(const Failure(NetworkException()));
      expect(toasts.length, 2);
    });

    test('omite los 401 (de la sesión se encarga el interceptor)', () {
      handler.report(const Failure(UnauthorizedException()));
      expect(toasts, isEmpty);
    });

    test('429 se muestra como advertencia', () {
      handler.report(const Failure(TooManyRequestsException('Espera')));
      expect(toasts.single, ('Espera', ToastType.warning));
    });

    test('si el toast falla, no lanza', () {
      final broken = ErrorHandler(showToast: (_, _) => throw StateError('x'));
      expect(
        () => broken.report(const Failure(ServerException())),
        returnsNormally,
      );
    });
  });

  testWidgets('el aviso aparece como toast sobre la app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => toastHost(child!),
        home: const Scaffold(),
      ),
    );

    ErrorHandler().report(
      const Failure(NetworkException()),
      fallback: 'No se pudo cargar',
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('No hay conexión con el servidor'), findsOneWidget);

    // Se agotan los temporizadores del toast
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
