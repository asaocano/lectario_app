import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/router/app_router_notifier.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/screens/author_screen.dart';
import 'package:lectario_app/presentation/screens/book_screen.dart';
import 'package:lectario_app/presentation/screens/forgot_password_screen.dart';
import 'package:lectario_app/presentation/screens/home_screen.dart';
import 'package:lectario_app/presentation/screens/reset_password_screen.dart';
import 'package:lectario_app/presentation/screens/login_screen.dart';
import 'package:lectario_app/presentation/screens/register_screen.dart';
import 'package:lectario_app/presentation/screens/splash_screen.dart';
import 'package:lectario_app/presentation/screens/verify_email_screen.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';

final goRouterProvider = Provider((ref) {
  final goRouterNotifier = ref.read(goRouterNotifierProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: goRouterNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      // Rutas públicas (accesibles sin sesión)
      final isLoggingInOrRegistering =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/verify-email' ||
          state.matchedLocation == '/forgot-password' ||
          state.matchedLocation == '/reset-password';
      final isSplash = state.matchedLocation == '/splash';

      // Mientras verifica el token guardado, cualquier ruta (incluida la que
      // el navegador/deep link intente abrir) se queda en el splash
      if (authState.authStatus == AuthStatus.checking) {
        return isSplash ? null : '/splash';
      }

      // Si no está autenticado y trata de entrar a páginas protegidas, va al login
      if (authState.authStatus == AuthStatus.unauthenticated &&
          !isLoggingInOrRegistering) {
        return '/login';
      }

      // Si ya está autenticado y está en splash, login o registro, va al home
      if (authState.authStatus == AuthStatus.authenticated &&
          (isLoggingInOrRegistering || isSplash)) {
        return '/';
      }

      return null; // Permite navegar con normalidad
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: SplashScreen.name,
        builder: (context, state) => const SplashScreen(),
      ),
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
        path: '/author/:id',
        name: AuthorScreen.name,
        // Un id que no es número no lleva a ningún autor
        redirect: (context, state) =>
            int.tryParse(state.pathParameters['id'] ?? '') == null ? '/' : null,
        builder: (context, state) =>
            AuthorScreen(authorId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/login',
        name: 'login-screen',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: ForgotPasswordScreen.name,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        name: ResetPasswordScreen.name,
        builder: (context, state) =>
            ResetPasswordScreen(email: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/register',
        name: 'register-screen',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        name: VerifyEmailScreen.name,
        // Sin datos del preregistro (p. ej. recarga en web) no hay nada que confirmar
        redirect: (context, state) =>
            state.extra is PendingRegistration ? null : '/register',
        builder: (context, state) =>
            VerifyEmailScreen(pending: state.extra as PendingRegistration),
      ),
      //Ruta defecto: primera vista
      GoRoute(path: '/', redirect: (context, state) => '/home/0'),
    ],
  );
});
