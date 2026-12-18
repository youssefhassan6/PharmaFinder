import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/auth_requests.dart';
import '../entities/user_session.dart';
import '../repositories/authentication_repository.dart';

/// Creates a customer account and returns the resulting identity state.
final class SignUp {
  const SignUp(this._repository);

  final AuthenticationRepository _repository;

  Future<Result<UserSession>> call({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final trimmedDisplayName = displayName?.trim();
    try {
      final request = SignUpRequest(
        email: email.trim(),
        password: password,
        displayName: (trimmedDisplayName == null || trimmedDisplayName.isEmpty)
            ? null
            : trimmedDisplayName,
      );
      return await _repository.signUp(request);
    } on ArgumentError {
      return const ResultFailure<UserSession>(
        Failure(
          'Enter your email and password.',
          code: 'auth.sign_up.invalid_input',
          category: FailureCategory.validation,
        ),
      );
    }
  }
}
