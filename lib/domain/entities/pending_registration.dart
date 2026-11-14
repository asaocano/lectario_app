/// Preregistro creado por la API: la cuenta existe pero no puede iniciar sesión
/// hasta que el usuario confirme su correo con el código que recibió.
class PendingRegistration {
  final int userId;
  final String email;

  /// `false` si la API no envió el código porque ya se había enviado otro a ese
  /// correo hace poco; en ese caso hay que esperar [retryAfterSeconds] y reenviar.
  final bool codeSent;
  final int retryAfterSeconds;

  const PendingRegistration({
    required this.userId,
    required this.email,
    required this.codeSent,
    this.retryAfterSeconds = 0,
  });
}
