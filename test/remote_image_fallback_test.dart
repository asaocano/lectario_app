import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';

void main() {
  testWidgets(
    'sin portada y solo con alto fijo, el aviso tiene proporción 2:3',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Align(child: SizedBox(height: 300, child: RemoteImage(null))),
        ),
      );

      final size = tester.getSize(find.byType(RemoteImage));
      expect(size.height, 300);
      expect(size.width, closeTo(200, 0.01));
    },
  );
}
