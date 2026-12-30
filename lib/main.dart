import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/notifications/push_notification_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:lectario_app/firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/router/app_router.dart';
import 'package:lectario_app/config/theme/app_theme.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Se instala antes que nada para capturar también los errores del arranque
  final errorHandler = ErrorHandler()..installGlobalHandlers();

  await dotenv.load();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // final deleteQuery = db.delete(db.bookshelf);
  // await deleteQuery.go();
  runApp(
    ProviderScope(
      overrides: [errorHandlerProvider.overrideWithValue(errorHandler)],
      child: const MainApp(),
    ),
  );
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El permiso de notificaciones se pide ya con sesión, no al abrir la app
    ref.listen(authStatusProvider, (_, status) {
      if (status == AuthStatus.authenticated) {
        ref.read(pushNotificationServiceProvider).register();
      }
    });

    final appRouterProvider = ref.watch(
      goRouterProvider,
    ); //Se obtiene el provider para el router

    return MaterialApp.router(
      routerConfig: appRouterProvider,
      debugShowCheckedModeBanner: false,
      theme: AppTheme().getTheme(),
      darkTheme: AppTheme().getDarkTheme(),
      builder: (context, child) => toastHost(child ?? const SizedBox.shrink()),
    );
  }
}
