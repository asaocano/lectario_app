import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

/// Paso 1: el usuario ingresa su correo y la API le envía un código de 6 dígitos.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  static const String name = 'forgot-password-screen';

  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSendPressed() async {
    final email = _emailController.text.trim();

    if (!_emailRegex.hasMatch(email)) {
      AppToast.warning('Ingresa un correo electrónico válido');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ref.read(authRepositoryProvider).forgotPassword(email);
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.fold(
      (failure) => ref
          .read(errorHandlerProvider)
          .report(failure, fallback: 'No se pudo enviar el código'),
      (_) {
        AppToast.info('Si el correo está registrado, recibirás un código');
        context.push('/reset-password', extra: email);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recupera tu contraseña',
                style: textStyles.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ingresa el correo con el que te registraste y te enviaremos un código de 6 dígitos.',
                style: textStyles.bodyMedium?.copyWith(
                  color: Colors.grey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _isLoading ? null : _onSendPressed(),
                decoration: InputDecoration(
                  labelText: 'Correo electrónico',
                  hintText: 'ej. user@ejemplo.com',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                  prefixIcon: const Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isLoading ? null : _onSendPressed,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Enviar código',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
