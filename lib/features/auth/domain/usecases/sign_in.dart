import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/auth_requests.dart';
import '../entities/user_session.dart';
import '../repositories/authentication_repository.dart';

/// Authenticates a customer with the auth-owned command contract.
final class SignIn {
  const SignIn(this._repository);

  final AuthenticationRepository _repository;

  Future<Result<UserSession>> call({
    required String email,
    required String password,
  }) async {
    try {
      final request = SignInRequest(email: email.trim(), password: password);
      return await _repository.signIn(request);
    } on ArgumentError {
      return const ResultFailure<UserSession>(
        Failure(
          'Enter your email and password.',
          code: 'auth.sign_in.invalid_input',
          category: FailureCategory.validation,
        ),
      );
    }
  }
}
