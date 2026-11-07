import 'package:formz/formz.dart';

enum LastNameError { empty, length }

class LastName extends FormzInput<String, LastNameError> {
  const LastName.pure() : super.pure('');
  const LastName.dirty(super.value) : super.dirty();

  String? get errorMessage {
    switch (error) {
      case LastNameError.empty:
        return 'El apellido no puede estar vacío';
      case LastNameError.length:
        return 'El apellido debe tener al menos 2 caracteres';
      default:
        return null;
    }
  }

  @override
  LastNameError? validator(String value) {
    if (value.isEmpty || value.trim().isEmpty) return LastNameError.empty;
    if (value.length < 2) return LastNameError.length;
    return null;
  }
}