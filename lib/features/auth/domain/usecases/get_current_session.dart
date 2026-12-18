import '../../../../core/error/result.dart';
import '../entities/user_session.dart';
import '../repositories/user_session_repository.dart';

/// Reads the current identity/session state without exposing credentials.
final class GetCurrentSession {
  const GetCurrentSession(this._repository);

  final UserSessionRepository _repository;

  Future<Result<UserSession>> call() => _repository.getCurrentSession();
}
