import '../entities/user_session.dart';
import '../repositories/user_session_repository.dart';

/// Observes authoritative session changes.
///
/// Consumers receive identity state only; tokens and credentials never leave
/// the auth boundary.
final class ObserveSession {
  const ObserveSession(this._repository);

  final UserSessionRepository _repository;

  Stream<UserSession> call() => _repository.observeSession();
}
