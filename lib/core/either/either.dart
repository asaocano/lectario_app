/// Resultado de una operación que puede fallar: [Left] contiene el error y
/// [Right] el valor correcto.
///
/// Al ser `sealed`, el compilador obliga a atender ambos casos.
sealed class Either<L, R> {
  const Either();

  /// Ejecuta la función que corresponda según el resultado.
  T fold<T>(T Function(L left) onLeft, T Function(R right) onRight) =>
      switch (this) {
        Left(:final value) => onLeft(value),
        Right(:final value) => onRight(value),
      };
}

final class Left<L, R> extends Either<L, R> {
  final L value;

  const Left(this.value);
}

final class Right<L, R> extends Either<L, R> {
  final R value;

  const Right(this.value);
}
