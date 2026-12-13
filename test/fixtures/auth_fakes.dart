import 'dart:async';

import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/auth_requests.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/domain/repositories/authentication_repository.dart';
import 'package:pharma_finder/features/auth/domain/repositories/user_session_repository.dart';

final authFixtureNow = DateTime.utc(2026, 1, 1, 12);

class FakeAuthenticationRepository implements AuthenticationRepository {
  FakeAuthenticationRepository()
    : _accounts = <String, String>{'existing@example.com': 'correct-password'};

  final Map<String, String> _accounts;
  int _nextUserId = 1;

  @override
  Future<Result<UserSession>> signUp(SignUpRequest request) async {
    if (_accounts.containsKey(request.email)) {
      return const ResultFailure(
        Failure(
          'An account already exists.',
          category: FailureCategory.conflict,
        ),
      );
    }
    _accounts[request.email] = request.password;
    return ResultSuccess(
      UserSession.authenticated(
        userId: 'user-${_nextUserId++}',
        displayName: request.displayName,
        email: request.email,
        authenticatedAt: authFixtureNow,
      ),
    );
  }

  @override
  Future<Result<UserSession>> signIn(SignInRequest request) async {
    if (_accounts[request.email] != request.password) {
      return const ResultFailure(
        Failure(
          'The credentials were not accepted.',
          category: FailureCategory.unauthorized,
        ),
      );
    }
    return ResultSuccess(
      UserSession.authenticated(
        userId: request.email == 'existing@example.com' ? 'user-0' : 'user-1',
        email: request.email,
        authenticatedAt: authFixtureNow,
      ),
    );
  }

  @override
  Future<Result<void>> requestPasswordReset(
    PasswordResetRequest request,
  ) async {
    return const ResultSuccess(null);
  }
}

class FakeUserSessionRepository implements UserSessionRepository {
  FakeUserSessionRepository({UserSession? initialSession})
    : _session = initialSession ?? UserSession.guest(),
      _controller = StreamController<UserSession>.broadcast(sync: true);

  UserSession _session;
  final StreamController<UserSession> _controller;

  @override
  Future<Result<UserSession>> getCurrentSession() async =>
      ResultSuccess(_session);

  @override
  Stream<UserSession> observeSession() => _controller.stream;

  @override
  Future<Result<void>> signOut() async {
    _session = UserSession.guest();
    _controller.add(_session);
    return const ResultSuccess(null);
  }

  void setSession(UserSession session) {
    _session = session;
    _controller.add(session);
  }

  Future<void> dispose() => _controller.close();
}
