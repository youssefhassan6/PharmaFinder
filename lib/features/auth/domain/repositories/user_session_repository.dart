import '../../../../core/error/result.dart';
import '../entities/user_session.dart';

abstract interface class UserSessionRepository {
  Future<Result<UserSession>> getCurrentSession();

  Stream<UserSession> observeSession();

  Future<Result<void>> signOut();
}
