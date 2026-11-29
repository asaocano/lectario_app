import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';
import 'package:lectario_app/shared/infrastructure/inputs/password.dart';

/// Paso 2: el usuario ingresa el código recibido y define su nueva contraseña.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  static const String name = 'reset-password-screen';

  final String email;

  const ResetPasswordScreen({super.key, required this.email});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  // La API ignora reenvíos antes de 60 s, así que el botón espera lo mismo
  static const _resendSeconds = 60;
  int _secondsLeft = _resendSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
      }
      if (mounted) setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onResetPressed() async {
    final code = _codeController.text.trim();
    final password = _passwordController.text;

    if (code.length != 6) {
      AppToast.warning('El código debe tener 6 dígitos');
      return;
    }

    final passwordError = Password.dirty(password).errorMessage;
    if (passwordError != null) {
      AppToast.warning(passwordError);
      return;
    }

    if (password != _confirmController.text) {
      AppToast.warning('Las contraseñas no coinciden');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ref
        .read(authRepositoryProvider)
        .resetPassword(email: widget.email, code: code, password: password);
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.fold(
      (failure) => ref
          .read(errorHandlerProvider)
          .report(failure, fallback: 'No se pudo cambiar la contraseña'),
      (_) {
        AppToast.success('Contraseña actualizada. Ya puedes iniciar sesión');
        context.go('/login');
      },
    );
  }

  Future<void> _onResendPressed() async {
    final result = await ref
        .read(authRepositoryProvider)
        .forgotPassword(widget.email);
    if (!mounted) return;

    result.fold(
      (failure) => ref
          .read(errorHandlerProvider)
          .report(failure, fallback: 'No se pudo reenviar el código'),
      (_) {
        AppToast.info(
          'Si el correo está registrado, te enviamos un nuevo código',
        );
        _startCountdown();
      },
    );
  }

  InputDecoration _decoration(
    BuildContext context, {
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.outline.withAlpha(50)),
      ),
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      counterText: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;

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
                'Nueva contraseña',
                style: textStyles.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ingresa el código que enviamos a ${widget.email} y elige tu nueva contraseña.',
                style: textStyles.bodyMedium?.copyWith(
                  color: Colors.grey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _decoration(
                  context,
                  label: 'Código de 6 dígitos',
                  icon: Icons.pin_outlined,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: _decoration(
                  context,
                  label: 'Nueva contraseña',
                  icon: Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _confirmController,
                obscureText: _obscurePassword,
                decoration: _decoration(
                  context,
                  label: 'Confirmar contraseña',
                  icon: Icons.lock_reset,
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
                  onPressed: _isLoading ? null : _onResetPressed,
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
                          'Cambiar contraseña',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _secondsLeft > 0 ? null : _onResendPressed,
                  child: Text(
                    _secondsLeft > 0
                        ? 'Reenviar código en ${_secondsLeft}s'
                        : 'Reenviar código',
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
