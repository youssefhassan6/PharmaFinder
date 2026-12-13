/// Base exception for failures that can be safely surfaced by the app.
sealed class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => code == null ? message : '$code: $message';
}

/// Use when an operation fails for an expected but non-specific reason.
final class UnexpectedException extends AppException {
  const UnexpectedException(super.message, {super.code});
}
