import '../../../../core/error/result.dart';
import '../../domain/entities/user_session.dart';
import '../../domain/repositories/user_session_repository.dart';
import '../datasources/auth_data_source.dart';
import 'auth_failure_mapper.dart';

/// Mock-backed implementation of [UserSessionRepository].
final class UserSessionRepositoryImpl implements UserSessionRepository {
  const UserSessionRepositoryImpl(this._dataSource);

  final AuthDataSource _dataSource;

  @override
  Future<Result<UserSession>> getCurrentSession() {
    return runAuthOperation<UserSession>(() async {
      final model = await _dataSource.getCurrentSession();
      return model.toDomain();
    });
  }

  @override
  Stream<UserSession> observeSession() {
    return _dataSource.observeSession().map((model) => model.toDomain());
  }

  @override
  Future<Result<void>> signOut() {
    return runAuthVoidOperation(_dataSource.signOut);
  }
}
