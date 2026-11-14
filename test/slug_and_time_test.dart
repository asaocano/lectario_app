import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/shared/infrastructure/inputs/slug.dart';
import 'package:lectario_app/utils/time_ago.dart';

void main() {
  group('Slug', () {
    SlugError? err(String v) => Slug.dirty(v).error;

    test('acepta letras, números, punto, guion bajo y guion medio', () {
      for (final ok in ['abc', 'mi_user.01', 'a-b_c.d', 'x' * 30]) {
        expect(err(ok), isNull, reason: ok);
      }
    });

    test('rechaza largo inválido', () {
      expect(err(''), SlugError.empty);
      expect(err('ab'), SlugError.length);
      expect(err('x' * 31), SlugError.length);
    });

    test('rechaza caracteres inválidos', () {
      for (final bad in ['Abc', 'a b', 'ñandú', 'a@b', 'a/b']) {
        expect(err(bad), SlugError.regex, reason: bad);
      }
    });

    test('rechaza puntos al inicio, al final o seguidos', () {
      for (final bad in ['.abc', 'abc.', 'a..b']) {
        expect(err(bad), SlugError.dots, reason: bad);
      }
    });
  });

  group('TimeAgo', () {
    final now = DateTime(2026, 11, 8, 12);

    test('formatos relativos', () {
      expect(TimeAgo.since(now, now: now), 'Hace un momento');
      expect(TimeAgo.since(now.subtract(const Duration(minutes: 1)), now: now), 'Hace 1 minuto');
      expect(TimeAgo.since(now.subtract(const Duration(minutes: 5)), now: now), 'Hace 5 minutos');
      expect(TimeAgo.since(now.subtract(const Duration(hours: 1)), now: now), 'Hace 1 hora');
      expect(TimeAgo.since(now.subtract(const Duration(days: 2)), now: now), 'Hace 2 días');
      expect(TimeAgo.since(now.subtract(const Duration(days: 60)), now: now), 'Hace 2 meses');
      expect(TimeAgo.since(now.subtract(const Duration(days: 800)), now: now), 'Hace 2 años');
    });

    test('fecha futura (reloj desfasado) no rompe', () {
      expect(TimeAgo.since(now.add(const Duration(hours: 3)), now: now), 'Hace un momento');
    });

    test('mes y año', () {
      expect(TimeAgo.monthYear(DateTime(2026, 11, 8)), 'noviembre de 2026');
      expect(TimeAgo.monthYear(DateTime(2024, 1, 1)), 'enero de 2024');
    });
  });
}
