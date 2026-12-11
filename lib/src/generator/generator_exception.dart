/// Thrown when the generator input is invalid or a project file is missing.
final class GeneratorException implements Exception {
  /// Creates an exception that carries a message for the user.
  const GeneratorException(this.message);

  /// Explains what is wrong and how to fix it.
  final String message;

  @override
  String toString() => message;
}
