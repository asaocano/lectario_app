import 'package:formz/formz.dart';

enum SlugError { empty, length, regex, dots }

// Mismas reglas que la API: 3 a 30 caracteres con letras, números, . _ -
const int slugMinLength = 3;
const int slugMaxLength = 30;

class Slug extends FormzInput<String, SlugError> {
  const Slug.pure() : super.pure('');
  const Slug.dirty(super.value) : super.dirty();

  String? get errorMessage {
    switch (error) {
      case SlugError.empty:
        return 'El nombre de usuario es necesario';
      case SlugError.length:
        return 'El nombre de usuario debe tener entre 3 y 30 caracteres';
      case SlugError.regex:
        return 'Solo se permiten letras, números, puntos, guiones bajos (_) y guiones medios (-)';
      case SlugError.dots:
        return 'No puede empezar ni terminar con un punto, ni tener dos puntos seguidos';
      default:
        return null;
    }
  }

  @override
  SlugError? validator(String value) {
    if (value.isEmpty || value.trim().isEmpty) return SlugError.empty;
    if (value.length < slugMinLength || value.length > slugMaxLength) {
      return SlugError.length;
    }
    if (!RegExp(r'^[a-z0-9._-]+$').hasMatch(value)) return SlugError.regex;
    if (value.startsWith('.') || value.endsWith('.') || value.contains('..')) {
      return SlugError.dots;
    }
    return null;
  }
}
