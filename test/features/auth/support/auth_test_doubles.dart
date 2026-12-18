import 'dart:async';

import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/auth_requests.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/domain/repositories/authentication_repository.dart';
import 'package:pharma_finder/features/auth/domain/repositories/user_session_repository.dart';
import 'package:pharma_finder/features/auth/domain/usecases/get_current_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/observe_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/request_password_reset.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_in.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_out.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_up.dart';
import 'package:pharma_finder/features/auth/presentation/cubit/auth_cubit.dart';

final authTestNow = DateTime.utc(2026, 1, 1, 12);

UserSession authenticatedSession({
  String userId = 'user-1',
  String email = 'customer@example.com',
  String? displayName,
}) {
  return UserSession.authenticated(
    userId: userId,
    email: email,
    displayName: displayName,
    authenticatedAt: authTestNow,
  );
}

Failure authTestFailure([String message = 'Test failure.']) {
  return Failure(
    message,
    code: 'auth.test',
    category: FailureCategory.unauthorized,
  );
}

final class FakeAuthenticationRepository implements AuthenticationRepository {
  FakeAuthenticationRepository({
    this.signInResult,
    this.signUpResult,
    this.passwordResetResult,
  });

  Result<UserSession>? signInResult;
  Result<UserSession>? signUpResult;
  Result<void>? passwordResetResult;

  Completer<Result<UserSession>>? signInGate;
  Completer<Result<UserSession>>? signUpGate;
  Completer<Result<void>>? passwordResetGate;

  SignInRequest? lastSignInRequest;
  SignUpRequest? lastSignUpRequest;
  PasswordResetRequest? lastPasswordResetRequest;

  @override
  Future<Result<UserSession>> signIn(SignInRequest request) async {
    lastSignInRequest = request;
    if (signInGate != null) return signInGate!.future;
    return signInResult ??
        ResultSuccess<UserSession>(authenticatedSession(email: request.email));
  }

  @override
  Future<Result<UserSession>> signUp(SignUpRequest request) async {
    lastSignUpRequest = request;
    if (signUpGate != null) return signUpGate!.future;
    return signUpResult ??
        ResultSuccess<UserSession>(
          authenticatedSession(
            email: request.email,
            displayName: request.displayName,
          ),
        );
  }

  @override
  Future<Result<void>> requestPasswordReset(
    PasswordResetRequest request,
  ) async {
    lastPasswordResetRequest = request;
    if (passwordResetGate != null) return passwordResetGate!.future;
    return passwordResetResult ?? const ResultSuccess<void>(null);
  }
}

final class FakeUserSessionRepository implements UserSessionRepository {
  FakeUserSessionRepository({UserSession? initialSession})
    : _session = initialSession ?? UserSession.guest(),
      _controller = StreamController<UserSession>.broadcast(sync: true);

  UserSession _session;
  final StreamController<UserSession> _controller;

  Completer<Result<UserSession>>? getSessionGate;
  Completer<Result<void>>? signOutGate;
  Result<void>? signOutResult;

  @override
  Future<Result<UserSession>> getCurrentSession() async {
    if (getSessionGate != null) return getSessionGate!.future;
    return ResultSuccess<UserSession>(_session);
  }

  @override
  Stream<UserSession> observeSession() => _controller.stream;

  @override
  Future<Result<void>> signOut() async {
    if (signOutGate != null) return signOutGate!.future;
    final result = signOutResult ?? const ResultSuccess<void>(null);
    if (result is ResultSuccess<void>) {
      setSession(UserSession.guest());
    }
    return result;
  }

  void setSession(UserSession session) {
    _session = session;
    if (!_controller.isClosed) {
      _controller.add(session);
    }
  }

  Future<void> dispose() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}

({
  AuthCubit cubit,
  FakeAuthenticationRepository auth,
  FakeUserSessionRepository session,
})
buildAuthHarness({
  FakeAuthenticationRepository? auth,
  FakeUserSessionRepository? session,
}) {
  final authRepository = auth ?? FakeAuthenticationRepository();
  final sessionRepository = session ?? FakeUserSessionRepository();
  return (
    cubit: AuthCubit(
      getCurrentSession: GetCurrentSession(sessionRepository),
      observeSession: ObserveSession(sessionRepository),
      signIn: SignIn(authRepository),
      signUp: SignUp(authRepository),
      requestPasswordReset: RequestPasswordReset(authRepository),
      signOut: SignOut(sessionRepository),
    ),
    auth: authRepository,
    session: sessionRepository,
  );
}
