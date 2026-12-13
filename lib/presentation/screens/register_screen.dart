import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';
import 'package:lectario_app/presentation/providers/register/register_form_provider.dart';

class RegisterScreen extends ConsumerWidget {
  static const String name = 'register-screen';
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registerForm = ref.watch(registerFormNotifierProvider);
    final notifier = ref.read(registerFormNotifierProvider.notifier);
    final textStyles = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(elevation: 0, scrolledUnderElevation: 0),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título con estilo literario/elegante acorde a la app
              Text(
                'Únete a Lectario',
                style: textStyles.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Crea tu cuenta para guardar tus lecturas, reseñas y metas.',
                style: textStyles.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              // 1. Nombre(s)
              TextField(
                onChanged: notifier.onFirstNameChanged,
                decoration: InputDecoration(
                  labelText: 'Nombre(s)',
                  errorText:
                      registerForm.firstName.isNotValid &&
                          !registerForm.firstName.isPure
                      ? registerForm.firstName.errorMessage
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Apellido(s)
              TextField(
                onChanged: notifier.onLastNameChanged,
                decoration: InputDecoration(
                  labelText: 'Apellido(s)',
                  errorText:
                      registerForm.lastName.isNotValid &&
                          !registerForm.lastName.isPure
                      ? registerForm.lastName.errorMessage
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Slug (Nombre de usuario único) con botón de revisión
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: notifier.onSlugChanged,
                      decoration: InputDecoration(
                        labelText: 'Slug (Usuario único)',
                        hintText: 'ej. mi_user.01',
                        errorText:
                            registerForm.slug.isNotValid &&
                                !registerForm.slug.isPure
                            ? registerForm.slug.errorMessage
                            : registerForm.slugErrorMsg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: colors.outline.withAlpha(50),
                          ),
                        ),
                        prefixIcon: const Icon(Icons.alternate_email),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(color: colors.outline.withAlpha(50)),
                      ),
                      onPressed: registerForm.slug.value.isNotEmpty
                          ? () async {
                              await notifier.checkSlug();
                              final msg = ref
                                  .read(registerFormNotifierProvider)
                                  .slugErrorMsg;
                              if (msg == null) {
                                AppToast.success('El usuario está disponible');
                              } else if (msg.startsWith('No disponible')) {
                                AppToast.warning(msg);
                              } else {
                                AppToast.error(msg);
                              }
                            }
                          : null,
                      child: const Text('Revisar'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Correo electrónico
              TextField(
                onChanged: notifier.onEmailChanged,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Correo electrónico',
                  errorText:
                      registerForm.email.isNotValid &&
                          !registerForm.email.isPure
                      ? registerForm.email.errorMessage
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // Contraseña
              TextField(
                onChanged: notifier.onPasswordChanged,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  errorText:
                      registerForm.password.isNotValid &&
                          !registerForm.password.isPure
                      ? registerForm.password.errorMessage
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                  prefixIcon: const Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 16),

              // Confirmar Contraseña (Validando que no esté en estado puro/vacío inicial)
              TextField(
                onChanged: notifier.onConfirmPasswordChanged,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirmar Contraseña',
                  errorText:
                      (!registerForm.confirmPassword.isPure &&
                          registerForm.password.value !=
                              registerForm.confirmPassword.value)
                      ? 'Las contraseñas no coinciden'
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                  prefixIcon: const Icon(Icons.lock_reset),
                ),
              ),
              const SizedBox(height: 16),

              // Fecha de nacimiento (Opcional)
              TextField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Fecha de nacimiento (Opcional)',
                  hintText: registerForm.birthDate ?? 'Selecciona una fecha',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                  prefixIcon: const Icon(Icons.calendar_today_outlined),
                  suffixIcon: registerForm.birthDate != null
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () => notifier.onBirthDateChanged(''),
                        )
                      : null,
                ),
                onTap: () async {
                  final pickedDate = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2000, 1, 1),
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (pickedDate != null) {
                    final formattedDate = pickedDate.toIso8601String().split(
                      'T',
                    )[0];
                    notifier.onBirthDateChanged(formattedDate);
                  }
                },
              ),
              const SizedBox(height: 32),

              // Botón Principal de Registro
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: registerForm.isPosting
                      ? null
                      : () async {
                          final result = await notifier.onSubmit();
                          if (result.error != null) {
                            AppToast.error(result.error!);
                            return;
                          }
                          // El registro se completa al confirmar el correo con el código
                          if (context.mounted) {
                            context.push(
                              '/verify-email',
                              extra: result.pending,
                            );
                          }
                        },
                  child: registerForm.isPosting
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Text(
                          'Registrarse',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),

              // Enlace de retorno a Login
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '¿Ya tienes una cuenta?',
                    style: textStyles.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.pop(),
                    child: const Text(
                      'Inicia sesión',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
