import '../../../../core/error/result.dart';
import '../../domain/entities/auth_requests.dart';
import '../../domain/entities/user_session.dart';
import '../../domain/repositories/authentication_repository.dart';
import '../datasources/auth_data_source.dart';
import 'auth_failure_mapper.dart';

/// Mock-backed implementation of [AuthenticationRepository].
final class AuthenticationRepositoryImpl implements AuthenticationRepository {
  const AuthenticationRepositoryImpl(this._dataSource);

  final AuthDataSource _dataSource;

  @override
  Future<Result<UserSession>> signUp(SignUpRequest request) {
    return runAuthOperation<UserSession>(() async {
      final model = await _dataSource.signUp(
        email: request.email,
        password: request.password,
        displayName: request.displayName,
      );
      return model.toDomain();
    });
  }

  @override
  Future<Result<UserSession>> signIn(SignInRequest request) {
    return runAuthOperation<UserSession>(() async {
      final model = await _dataSource.signIn(
        email: request.email,
        password: request.password,
      );
      return model.toDomain();
    });
  }

  @override
  Future<Result<void>> requestPasswordReset(PasswordResetRequest request) {
    return runAuthVoidOperation(
      () => _dataSource.requestPasswordReset(email: request.email),
    );
  }
}
