import 'app_exception.dart';

enum FailureCategory {
  unauthenticated,
  unauthorized,
  notFound,
  validation,
  conflict,
  network,
  serviceUnavailable,
  staleAvailability,
}

/// A domain-friendly representation of an operation failure.
final class Failure {
  const Failure(this.message, {this.code, this.category});

  final String message;
  final String? code;
  final FailureCategory? category;

  factory Failure.fromObject(Object error) {
    if (error is AppException) {
      return Failure(error.message, code: error.code);
    }

    return const Failure('Something went wrong. Please try again.');
  }

  @override
  String toString() => code == null ? message : '$code: $message';
}
