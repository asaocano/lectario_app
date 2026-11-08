import 'package:flutter/material.dart';

/// Pantalla inicial mientras se verifica el token de sesión guardado.
/// No navega por sí misma: el redirect de go_router decide a dónde ir
/// cuando el estado de autenticación deja de ser `checking`.
class SplashScreen extends StatelessWidget {
  static const String name = 'splash-screen';

  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
