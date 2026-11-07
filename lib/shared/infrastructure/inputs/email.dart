import 'package:formz/formz.dart';

enum EmailError { empty, format }

class Email extends FormzInput<String, EmailError> {
  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*$',
  );

  const Email.pure() : super.pure('');
  const Email.dirty(super.value) : super.dirty();

  String? get errorMessage {
    switch (error) {
      case EmailError.empty:
        return 'El correo electrónico no puede estar vacío';
      case EmailError.format:
        return 'El correo electrónico no tiene un formato válido';
      default:
        return null;
    }
  }

  @override
  EmailError? validator(String value) {
    if (value.isEmpty || value.trim().isEmpty) return EmailError.empty;
    if (!_emailRegExp.hasMatch(value)) return EmailError.format;
    return null;
  }
}