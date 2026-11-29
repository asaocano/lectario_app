import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';

void main() {
  Widget host(String? url) => MaterialApp(
    home: RemoteImage(url, width: 50, height: 70, loading: const Text('...')),
  );

  testWidgets('sin URL muestra el icono', (tester) async {
    await tester.pumpWidget(host(null));

    expect(find.byIcon(Icons.book), findsOneWidget);
  });

  testWidgets('reintenta y, si sigue fallando, muestra el icono', (
    tester,
  ) async {
    // En las pruebas toda petición de red falla
    await tester.pumpWidget(host('https://example.com/portada.jpg'));

    for (var attempt = 0; attempt < RemoteImage.maxRetries; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.book), findsNothing);
      await tester.pump(Duration(seconds: attempt + 1));
    }
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.book), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
