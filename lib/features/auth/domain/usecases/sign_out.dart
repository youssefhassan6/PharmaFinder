import '../../../../core/error/result.dart';
import '../repositories/user_session_repository.dart';

/// Clears the authenticated session through the auth boundary.
final class SignOut {
  const SignOut(this._repository);

  final UserSessionRepository _repository;

  Future<Result<void>> call() => _repository.signOut();
}
