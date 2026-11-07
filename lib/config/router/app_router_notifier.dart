import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';

/*
 * Este provider actúa como puente entre:
 * - Riverpod (AuthNotifier)
 * - go_router (ChangeNotifier)
 *
 * Convierte cambios de autenticación en notificaciones que el router puede entender
 */

//Provider que expone un ChangeNotifier para reaccionar a cambios de autenticación
final goRouterNotifierProvider = Provider((ref) {
  final authNotifier = ref.read(
    authProvider.notifier,
  ); //Se obtiene el notifier del authProvider (sin suscribirse a cambios)
  return GoRouterNotifier(
    authNotifier,
  ); //Se inyecta el authNotifier para poder reaccionar a sus cambios
});

//Notifier para notificar cambios
class GoRouterNotifier extends ChangeNotifier {
  final AuthNotifier _authNotifier;

  AuthStatus _authStatus = AuthStatus
      .checking; //Estado inicial de autenticación (usualmente usado para splash/loading)

  GoRouterNotifier(this._authNotifier) {
    //Se suscribe a los cambios del estado de AuthNotifier para reaccionar a cambios de autenticación
    _authNotifier.addListener((state) {
      authStatus = state.authStatus;
    });
  }

  AuthStatus get authStatus =>
      _authStatus; //Método get para acceder al authStatus

  //Setter que actualiza el estado interno y notifica a los listeners
  set authStatus(AuthStatus value) {
    _authStatus = value; //Se actualiza el valor en el estado del provider
    notifyListeners(); //Notifica a los listeners (ej: go_router) para evaluar redirecciones
  }
}
