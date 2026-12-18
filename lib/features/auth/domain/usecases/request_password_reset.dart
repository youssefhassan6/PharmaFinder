import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/auth_requests.dart';
import '../repositories/authentication_repository.dart';

/// Requests a password reset through the auth-owned command contract.
final class RequestPasswordReset {
  const RequestPasswordReset(this._repository);

  final AuthenticationRepository _repository;

  Future<Result<void>> call({required String email}) async {
    try {
      final request = PasswordResetRequest(email: email.trim());
      return await _repository.requestPasswordReset(request);
    } on ArgumentError {
      return const ResultFailure<void>(
        Failure(
          'Enter your email address.',
          code: 'auth.password_reset.invalid_input',
          category: FailureCategory.validation,
        ),
      );
    }
  }
}
