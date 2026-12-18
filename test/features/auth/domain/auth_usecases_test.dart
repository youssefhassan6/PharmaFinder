import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/get_current_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/observe_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/request_password_reset.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_in.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_out.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_up.dart';

import '../support/auth_test_doubles.dart';

void main() {
  test('sign-in trims email and delegates the request', () async {
    final repository = FakeAuthenticationRepository();
    final result = await SignIn(repository)(
      email: '  customer@example.com  ',
      password: 'secret',
    );

    expect(result, isA<ResultSuccess>());
    expect(repository.lastSignInRequest?.email, 'customer@example.com');
    expect(repository.lastSignInRequest?.password, 'secret');
  });

  test(
    'sign-in reports blank input as validation without calling repository',
    () async {
      final repository = FakeAuthenticationRepository();
      final result = await SignIn(repository)(email: '   ', password: 'secret');

      expect(result, isA<ResultFailure>());
      expect(
        (result as ResultFailure).failure.category,
        FailureCategory.validation,
      );
      expect(repository.lastSignInRequest, isNull);
    },
  );

  test('sign-up normalizes email and optional display name', () async {
    final repository = FakeAuthenticationRepository();
    final result = await SignUp(repository)(
      email: ' new@example.com ',
      password: 'secret',
      displayName: '   ',
    );

    expect(result, isA<ResultSuccess>());
    expect(repository.lastSignUpRequest?.email, 'new@example.com');
    expect(repository.lastSignUpRequest?.displayName, isNull);

    await SignUp(repository)(
      email: 'new@example.com',
      password: 'secret',
      displayName: '  Named User  ',
    );
    expect(repository.lastSignUpRequest?.displayName, 'Named User');
  });

  test('password reset trims email and validates blank input', () async {
    final repository = FakeAuthenticationRepository();
    final useCase = RequestPasswordReset(repository);

    final success = await useCase(email: '  customer@example.com  ');
    expect(success, isA<ResultSuccess<void>>());
    expect(repository.lastPasswordResetRequest?.email, 'customer@example.com');

    final failure = await useCase(email: '  ');
    expect(failure, isA<ResultFailure<void>>());
    expect(
      (failure as ResultFailure<void>).failure.category,
      FailureCategory.validation,
    );
  });

  test('session use cases delegate to the session repository', () async {
    final repository = FakeUserSessionRepository(
      initialSession: authenticatedSession(),
    );

    final current = await GetCurrentSession(repository)();
    expect((current as ResultSuccess).value.isAuthenticated, isTrue);

    final emitted = <dynamic>[];
    final subscription = ObserveSession(repository)().listen(emitted.add);
    repository.setSession(UserSession.guest());

    expect(emitted.single.isAuthenticated, isFalse);

    final signOut = await SignOut(repository)();
    expect(signOut, isA<ResultSuccess<void>>());
    await subscription.cancel();
    await repository.dispose();
  });

  test('repository failures pass through use cases', () async {
    final repository = FakeAuthenticationRepository(
      signInResult: ResultFailure(authTestFailure('Rejected.')),
    );
    final result = await SignIn(repository)(
      email: 'customer@example.com',
      password: 'secret',
    );

    expect(result, isA<ResultFailure>());
    expect((result as ResultFailure).failure.message, 'Rejected.');
  });
}
