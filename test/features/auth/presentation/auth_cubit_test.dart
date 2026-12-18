import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/presentation/cubit/auth_state.dart';
import 'package:pharma_finder/shared/models/async_state.dart';

import '../support/auth_test_doubles.dart';

void main() {
  test('initialize loads the current session and observes changes', () async {
    final harness = buildAuthHarness();
    final states = <AuthState>[];
    final subscription = harness.cubit.stream.listen(states.add);

    await harness.cubit.initialize();

    expect(harness.cubit.state.session, isA<AsyncSuccess<UserSession>>());
    expect(harness.cubit.state.isGuest, isTrue);
    expect(states.first.session, isA<AsyncLoading<UserSession>>());

    harness.session.setSession(authenticatedSession());
    expect(harness.cubit.state.isAuthenticated, isTrue);
    expect(harness.cubit.state.currentSession?.userId, 'user-1');

    await subscription.cancel();
    await harness.cubit.close();
    await harness.session.dispose();
  });

  test('initialize failure is retryable', () async {
    final repository = FakeUserSessionRepository();
    repository.getSessionGate = Completer<Result<UserSession>>()
      ..complete(
        ResultFailure<UserSession>(
          Failure('Offline.', category: FailureCategory.network),
        ),
      );
    final harness = buildAuthHarness(session: repository);

    await harness.cubit.initialize();
    expect(harness.cubit.state.session, isA<AsyncFailure<UserSession>>());

    repository.getSessionGate = null;
    await harness.cubit.initialize();
    expect(harness.cubit.state.session, isA<AsyncSuccess<UserSession>>());

    await harness.cubit.close();
    await repository.dispose();
  });

  test(
    'sign-in and sign-up have independent loading and failure states',
    () async {
      final auth = FakeAuthenticationRepository(
        signInResult: ResultFailure<UserSession>(authTestFailure('Wrong.')),
      );
      final harness = buildAuthHarness(auth: auth);

      await harness.cubit.signIn(email: 'a@example.com', password: 'secret');

      expect(harness.cubit.state.signIn, isA<AsyncFailure<UserSession>>());
      expect(harness.cubit.state.signUp, isA<AsyncInitial<UserSession>>());
      expect(
        harness.cubit.state.failureFor(AuthCommand.signIn)?.message,
        'Wrong.',
      );
      expect(harness.cubit.state.failureFor(AuthCommand.signUp), isNull);

      await harness.cubit.signUp(email: 'b@example.com', password: 'secret');
      expect(harness.cubit.state.signUp, isA<AsyncSuccess<UserSession>>());
      expect(harness.cubit.state.isAuthenticated, isTrue);
      expect(auth.lastSignUpRequest?.email, 'b@example.com');

      await harness.cubit.close();
      await harness.session.dispose();
    },
  );

  test('commands expose loading state while the future is pending', () async {
    final auth = FakeAuthenticationRepository()
      ..signInGate = Completer<Result<UserSession>>();
    final harness = buildAuthHarness(auth: auth);

    final pending = harness.cubit.signIn(
      email: 'a@example.com',
      password: 'secret',
    );
    await Future<void>.delayed(Duration.zero);

    expect(harness.cubit.state.signIn, isA<AsyncLoading<UserSession>>());
    expect(harness.cubit.state.isLoading(AuthCommand.signIn), isTrue);

    auth.signInGate!.complete(
      ResultSuccess<UserSession>(authenticatedSession()),
    );
    await pending;

    expect(harness.cubit.state.signIn, isA<AsyncSuccess<UserSession>>());
    await harness.cubit.close();
    await harness.session.dispose();
  });

  test('password reset success and failure are isolated', () async {
    final auth = FakeAuthenticationRepository();
    final harness = buildAuthHarness(auth: auth);

    await harness.cubit.requestPasswordReset(email: 'a@example.com');
    expect(harness.cubit.state.passwordReset, isA<AsyncSuccess<void>>());
    expect(harness.cubit.state.isSuccess(AuthCommand.passwordReset), isTrue);

    auth.passwordResetResult = ResultFailure<void>(
      Failure('Unavailable.', category: FailureCategory.serviceUnavailable),
    );
    await harness.cubit.requestPasswordReset(email: 'a@example.com');
    expect(harness.cubit.state.passwordReset, isA<AsyncFailure<void>>());
    expect(
      harness.cubit.state.failureFor(AuthCommand.passwordReset)?.message,
      'Unavailable.',
    );

    await harness.cubit.close();
    await harness.session.dispose();
  });

  test('sign-out success clears the session; failure keeps it', () async {
    final repository = FakeUserSessionRepository(
      initialSession: authenticatedSession(),
    );
    final harness = buildAuthHarness(session: repository);

    await harness.cubit.initialize();
    repository.signOutResult = ResultFailure<void>(authTestFailure('Blocked.'));
    await harness.cubit.signOut();

    expect(harness.cubit.state.signOut, isA<AsyncFailure<void>>());
    expect(harness.cubit.state.isAuthenticated, isTrue);
    expect(
      harness.cubit.state.failureFor(AuthCommand.signOut)?.message,
      'Blocked.',
    );

    repository.signOutResult = null;
    await harness.cubit.signOut();

    expect(harness.cubit.state.signOut, isA<AsyncSuccess<void>>());
    expect(harness.cubit.state.isGuest, isTrue);

    await harness.cubit.close();
    await repository.dispose();
  });

  test(
    'resetCommandState clears feedback without dropping the session',
    () async {
      final harness = buildAuthHarness();
      await harness.cubit.initialize();
      await harness.cubit.signUp(email: 'a@example.com', password: 'secret');

      harness.cubit.resetCommandState(AuthCommand.signUp);

      expect(harness.cubit.state.signUp, isA<AsyncInitial<UserSession>>());
      expect(harness.cubit.state.session, isA<AsyncSuccess<UserSession>>());

      await harness.cubit.close();
      await harness.session.dispose();
    },
  );
}
