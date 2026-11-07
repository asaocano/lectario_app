import 'package:formz/formz.dart';

enum PasswordError { empty, length, regex }

class Password extends FormzInput<String, PasswordError> {
  const Password.pure() : super.pure('');
  const Password.dirty(super.value) : super.dirty();

  String? get errorMessage {
    switch (error) {
      case PasswordError.empty:
        return 'La contraseña no puede estar vacía';
      case PasswordError.length:
        return 'La contraseña debe tener al menos 8 caracteres';
      case PasswordError.regex:
        return 'La contraseña debe contener al menos una letra mayúscula, un número y un carácter especial';
      default:
        return null;
    }
  }

  @override
  PasswordError? validator(String value) {
    if (value.isEmpty || value.trim().isEmpty) return PasswordError.empty;
    if (value.length < 8 ) return PasswordError.length;
    if (!RegExp(r'^(?=.*[A-Z])(?=.*\d)(?=.*[^a-zA-Z0-9\s]).{6,}$').hasMatch(value)) {
      return PasswordError.regex;
    }
    return null;
  }
}