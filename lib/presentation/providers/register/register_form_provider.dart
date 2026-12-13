import 'package:lectario_app/domain/repositories/auth/auth_repository.dart';
import 'package:formz/formz.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';
import 'package:lectario_app/domain/entities/register_form.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/shared/infrastructure/inputs/inputs.dart';
import 'package:lectario_app/shared/infrastructure/inputs/last_name.dart';
import 'package:riverpod/legacy.dart';

final registerFormNotifierProvider =
    StateNotifierProvider.autoDispose<RegisterFormNotifier, RegisterFormState>((
      ref,
    ) {
      final authRepository = ref.watch(authRepositoryProvider);
      return RegisterFormNotifier(authRepository: authRepository);
    });

class RegisterFormNotifier extends StateNotifier<RegisterFormState> {
  final AuthRepository authRepository;

  RegisterFormNotifier({required this.authRepository})
    : super(RegisterFormState());

  void onFirstNameChanged(String value) {
    state = state.copyWith(firstName: Name.dirty(value));
    _validateForm();
  }

  void onLastNameChanged(String value) {
    state = state.copyWith(lastName: LastName.dirty(value));
    _validateForm();
  }

  void onSlugChanged(String value) {
    state = state.copyWith(
      slug: Slug.dirty(value.trim().toLowerCase()),
      slugErrorMsg: null, // Limpiamos error previo al escribir
    );
    _validateForm();
  }

  void onEmailChanged(String value) {
    state = state.copyWith(email: Email.dirty(value));
    _validateForm();
  }

  void onPasswordChanged(String value) {
    state = state.copyWith(password: Password.dirty(value));
    _validateForm();
  }

  void onConfirmPasswordChanged(String value) {
    state = state.copyWith(confirmPassword: Password.dirty(value));
    _validateForm();
  }

  void onBirthDateChanged(String date) {
    state = state.copyWith(birthDate: date);
  }

  void _validateForm() {
    final passwordsMatch = state.password.value == state.confirmPassword.value;
    final isValid =
        Formz.validate([
          state.firstName,
          state.lastName,
          state.slug,
          state.email,
          state.password,
          state.confirmPassword,
        ]) &&
        passwordsMatch;

    state = state.copyWith(isValid: isValid);
  }

  /// Método independiente para revisar la disponibilidad del slug desde un botón en la UI
  Future<void> checkSlug() async {
    if (state.slug.value.isEmpty) return;

    final result = await authRepository.checkSlugAvailability(state.slug.value);
    if (!mounted) return;

    state = state.copyWith(
      slugErrorMsg: result.fold(
        // Ej: sin conexión, o la API rechazó el formato (400)
        (failure) =>
            failure.messageOr('Error al verificar el nombre de usuario'),
        (slug) => slug.isAvailable
            ? null
            : 'No disponible. Sugerencia: ${slug.suggestedSlug ?? "otro"}',
      ),
    );
  }

  /// Método de registro que interrumpe el proceso si detecta que el slug está en uso.
  /// Si la API crea el preregistro devuelve `pending` (hay que confirmar el correo con
  /// el código recibido); si no, `error` trae el mensaje a mostrar.
  Future<({String? error, PendingRegistration? pending})> onSubmit() async {
    _validateForm();
    if (!state.isValid) {
      return (error: 'Revisa los campos del formulario', pending: null);
    }

    state = state.copyWith(isPosting: true, slugErrorMsg: null);

    final formModel = RegisterForm(
      firstName: state.firstName.value,
      lastName: state.lastName.value,
      email: state.email.value,
      password: state.password.value,
      slug: state.slug.value,
      birthDate: state.birthDate,
    );

    final result = await authRepository.register(formModel);

    return result.fold(
      (failure) {
        // Ej: correo ya registrado (409) o validaciones del API (400)
        final message = failure.messageOr('No se pudo completar el registro');
        if (mounted) {
          state = state.copyWith(
            isPosting: false,
            // Si el problema es el usuario, se marca también en su campo
            slugErrorMsg: failure.cause is SlugTakenException ? message : null,
          );
        }
        return (error: message, pending: null);
      },
      (pending) {
        if (mounted) state = state.copyWith(isPosting: false);
        return (error: null, pending: pending);
      },
    );
  }
}

class RegisterFormState {
  final bool isPosting;
  final bool isValid;
  final Name firstName;
  final LastName lastName;
  final Slug slug;
  final Email email;
  final Password password;
  final Password confirmPassword;
  final String? birthDate; // Formato "YYYY-MM-DD"
  final String?
  slugErrorMsg; // Mensaje si el backend rechaza el slug por disponibilidad

  RegisterFormState({
    this.isPosting = false,
    this.isValid = false,
    this.firstName = const Name.pure(),
    this.lastName = const LastName.pure(),
    this.slug = const Slug.pure(),
    this.email = const Email.pure(),
    this.password = const Password.pure(),
    this.confirmPassword = const Password.pure(),
    this.birthDate,
    this.slugErrorMsg,
  });

  RegisterFormState copyWith({
    bool? isPosting,
    bool? isValid,
    Name? firstName,
    LastName? lastName,
    Slug? slug,
    Email? email,
    Password? password,
    Password? confirmPassword,
    String? birthDate,
    String? slugErrorMsg,
  }) {
    return RegisterFormState(
      isPosting: isPosting ?? this.isPosting,
      isValid: isValid ?? this.isValid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      slug: slug ?? this.slug,
      email: email ?? this.email,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      birthDate: birthDate ?? this.birthDate,
      slugErrorMsg: slugErrorMsg,
    );
  }
}
