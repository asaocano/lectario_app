import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/router/app_router_notifier.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/screens/book_screen.dart';
import 'package:lectario_app/presentation/screens/home_screen.dart';
import 'package:lectario_app/presentation/screens/login_screen.dart';
import 'package:lectario_app/presentation/screens/register_screen.dart';

final goRouterProvider = Provider((ref) {
  final goRouterNotifier = ref.read(goRouterNotifierProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: goRouterNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggingInOrRegistering =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      // Mientras verifica si hay token guardado, mostrar pantalla de carga o Splash
      if (authState.authStatus == AuthStatus.checking) {
        return '/splash';
      }

      // Si no está autenticado y trata de entrar a páginas protegidas, va al login
      if (authState.authStatus == AuthStatus.unauthenticated &&
          !isLoggingInOrRegistering) {
        return '/login';
      }

      // Si ya está autenticado y está en el login o registro, lo manda directo al home
      if (authState.authStatus == AuthStatus.authenticated &&
          isLoggingInOrRegistering) {
        return '/';
      }

      return null; // Permite navegar con normalidad
    },
    routes: [
      GoRoute(
        path: '/home/:view',
        name: HomeScreen.name,
        builder: (context, state) {
          final pageIndex = int.parse(state.pathParameters['view'] ?? '0');
          return HomeScreen(viewIndex: pageIndex);
        },
        //Ruta anidada a los detalles de un libro (independientemente de la vista en la que esté)
        routes: [
          GoRoute(
            path: 'book',
            name: BookScreen.name,
            builder: (context, state) {
              return BookScreen();
            },
          ),
        ],
      ),
      GoRoute(
        path: '/login',
        name: 'login-screen',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register-screen',
        builder: (context, state) => const RegisterScreen(),
      ),
      //Ruta defecto: primera vista
      GoRoute(path: '/', redirect: (context, state) => '/home/0'),
    ],
  );
});
