import 'package:formz/formz.dart';

enum SlugError { empty, length, regex }

class Slug extends FormzInput<String, SlugError> {
  const Slug.pure() : super.pure('');
  const Slug.dirty(super.value) : super.dirty();

  String? get errorMessage {
    switch (error) {
      case SlugError.empty:
        return 'El nombre de usuario es necesario';
      case SlugError.length:
        return 'El nombre de usuario debe tener al menos 3 caracteres';
      case SlugError.regex:
        return 'El nombre de usuario solo puede contener letras minúsculas, números y guiones bajos';
      default:
        return null;
    }
  }

  @override
  SlugError? validator(String value) {
    if (value.isEmpty || value.trim().isEmpty) return SlugError.empty;
    if (value.length < 3) return SlugError.length;
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(value)) return SlugError.length;
    return null;
  }
}
