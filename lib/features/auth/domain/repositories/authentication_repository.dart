import '../../../../core/error/result.dart';
import '../entities/auth_requests.dart';
import '../entities/user_session.dart';

abstract interface class AuthenticationRepository {
  Future<Result<UserSession>> signUp(SignUpRequest request);

  Future<Result<UserSession>> signIn(SignInRequest request);

  Future<Result<void>> requestPasswordReset(PasswordResetRequest request);
}
