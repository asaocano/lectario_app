import 'package:formz/formz.dart';

// --- Textos generales (firstName, lastName, slug) ---
enum NameError { empty, length }

class Name extends FormzInput<String, NameError> {
  const Name.pure() : super.pure('');
  const Name.dirty(super.value) : super.dirty();

  String? get errorMessage {
    switch (error) {
      case NameError.empty:
        return 'El nombre no puede estar vacío';
      case NameError.length:
        return 'El nombre debe tener al menos 2 caracteres';
      default:
        return null;
    }
  }

  @override
  NameError? validator(String value) {
    if (value.isEmpty || value.trim().isEmpty) return NameError.empty;
    if (value.length < 2) return NameError.length;
    return null;
  }
}