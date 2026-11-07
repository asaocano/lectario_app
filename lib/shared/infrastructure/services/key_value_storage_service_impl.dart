import 'package:lectario_app/shared/infrastructure/services/key_value_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KeyValueStorageServiceImpl extends KeyValueStorageService {
  //Obtener la instancia de SharedPreferences
  Future<SharedPreferences> getSharedPrefs() async {
    return await SharedPreferences.getInstance();
  }

  @override
  //Obtener el valor de una clave específica
  Future<T?> getValue<T>(String key) async {
    final prefs = await getSharedPrefs();

    switch (T) {
      case int: //Si el tipo es int, obtener el valor como int
        return prefs.getInt(key) as T?;

      case String: //Si el tipo es String, obtener el valor como String
        return prefs.getString(key) as T?;

      default:
        throw UnimplementedError(
          'Get not implemented for type ${T.runtimeType}',
        );
    }
  }

  @override
  Future<bool> removeKey(String key) async {
    final prefs = await getSharedPrefs();
    return await prefs.remove(key);
  }

  @override
  Future<void> setKeyValue<T>(String key, T value) async {
    final prefs = await getSharedPrefs();

    switch (T) {
      case int: //Si el tipo es int, guardar el valor como int
        prefs.setInt(key, value as int);
        break;

      case String: //Si el tipo es String, guardar el valor como String
        prefs.setString(key, value as String);
        break;

      default:
        throw UnimplementedError(
          'Set not implemented for type ${T.runtimeType}',
        );
    }
  }
}
