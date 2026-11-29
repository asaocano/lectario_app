import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/pending_registration.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

/// Paso final del registro: el usuario confirma su correo con el código de 6 dígitos
/// que recibió. Hasta entonces su cuenta queda como preregistro y no puede iniciar sesión.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  static const String name = 'verify-email-screen';

  final PendingRegistration pending;

  const VerifyEmailScreen({super.key, required this.pending});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;

  // La API ignora reenvíos antes de 60 s por correo, así que el botón espera lo mismo
  static const _resendSeconds = 60;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.pending.codeSent) {
      _startCountdown(_resendSeconds);
    } else {
      // La API no mandó código porque ya se había enviado otro a este correo hace poco
      _startCountdown(
        widget.pending.retryAfterSeconds > 0
            ? widget.pending.retryAfterSeconds
            : _resendSeconds,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppToast.info(
          'Ya enviamos un código a este correo hace poco. '
          'Revísalo o pide uno nuevo en unos segundos',
        );
      });
    }
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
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
    super.dispose();
  }

  Future<void> _onConfirmPressed() async {
    final code = _codeController.text.trim();

    if (code.length != 6) {
      AppToast.warning('El código debe tener 6 dígitos');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ref
        .read(authRepositoryProvider)
        .verifyEmail(userId: widget.pending.userId, code: code);
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.fold(
      (failure) {
        switch (failure.cause) {
          // El preregistro ya no existe (expiró o otra cuenta tomó el correo/usuario)
          case NotFoundException():
            _restartRegistration(
              'Tu registro ya no está disponible. Regístrate de nuevo',
            );
          case ConflictException(:final message):
            _restartRegistration(
              message ?? 'Tu registro ya no está disponible',
            );
          default:
            ref
                .read(errorHandlerProvider)
                .report(failure, fallback: 'No se pudo confirmar el correo');
        }
      },
      (_) {
        AppToast.success('Correo confirmado. Ya puedes iniciar sesión');
        context.go('/login');
      },
    );
  }

  Future<void> _onResendPressed() async {
    final result = await ref
        .read(authRepositoryProvider)
        .resendVerification(widget.pending.userId);
    if (!mounted) return;

    result.fold(
      (failure) {
        if (failure.cause is NotFoundException) {
          _restartRegistration(
            'Tu registro ya no está disponible. Regístrate de nuevo',
          );
          return;
        }
        ref
            .read(errorHandlerProvider)
            .report(failure, fallback: 'No se pudo reenviar el código');
        if (failure.cause is TooManyRequestsException) {
          _startCountdown(_resendSeconds);
        }
      },
      (_) {
        AppToast.info('Te enviamos un nuevo código');
        _startCountdown(_resendSeconds);
      },
    );
  }

  void _restartRegistration(String reason) {
    AppToast.error(reason);
    context.go('/register');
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
                'Confirma tu correo',
                style: textStyles.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Para completar tu registro, ingresa el código de 6 dígitos que enviamos a ${widget.pending.email}.',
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
                autofocus: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onSubmitted: (_) => _isLoading ? null : _onConfirmPressed(),
                decoration: InputDecoration(
                  labelText: 'Código de 6 dígitos',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.outline.withAlpha(50)),
                  ),
                  prefixIcon: const Icon(Icons.pin_outlined),
                  counterText: '',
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
                  onPressed: _isLoading ? null : _onConfirmPressed,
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
                          'Confirmar correo',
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
