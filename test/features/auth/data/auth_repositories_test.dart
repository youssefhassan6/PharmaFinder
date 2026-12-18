import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/data/datasources/mock_auth_data_source.dart';
import 'package:pharma_finder/features/auth/data/repositories/authentication_repository_impl.dart';
import 'package:pharma_finder/features/auth/data/repositories/user_session_repository_impl.dart';
import 'package:pharma_finder/features/auth/domain/entities/auth_requests.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';

void main() {
  test('authentication repository translates successful commands', () async {
    final source = MockAuthDataSource();
    final repository = AuthenticationRepositoryImpl(source);

    final signIn = await repository.signIn(
      SignInRequest(
        email: 'existing@example.com',
        password: 'correct-password',
      ),
    );
    expect(signIn, isA<ResultSuccess<UserSession>>());
    expect((signIn as ResultSuccess<UserSession>).value.userId, 'user-0');

    final signUp = await repository.signUp(
      SignUpRequest(email: 'new@example.com', password: 'password'),
    );
    expect(signUp, isA<ResultSuccess<UserSession>>());
    expect((signUp as ResultSuccess<UserSession>).value.userId, 'user-1');

    final reset = await repository.requestPasswordReset(
      PasswordResetRequest(email: 'unknown@example.com'),
    );
    expect(reset, isA<ResultSuccess<void>>());
    await source.dispose();
  });

  test(
    'authentication repository maps failures to safe domain failures',
    () async {
      final source = MockAuthDataSource(
        signInFailure: AuthDataFailure.invalidCredentials,
      );
      final repository = AuthenticationRepositoryImpl(source);

      final invalid = await repository.signIn(
        SignInRequest(email: 'existing@example.com', password: 'wrong'),
      );
      expect(invalid, isA<ResultFailure<UserSession>>());
      final failure = (invalid as ResultFailure<UserSession>).failure;
      expect(failure.category, FailureCategory.unauthorized);
      expect(failure.code, 'auth.invalid_credentials');
      expect(failure.message, isNotEmpty);

      final networkSource = MockAuthDataSource(
        signUpFailure: AuthDataFailure.network,
      );
      final networkRepository = AuthenticationRepositoryImpl(networkSource);
      final network = await networkRepository.signUp(
        SignUpRequest(email: 'new@example.com', password: 'password'),
      );
      expect(
        (network as ResultFailure<UserSession>).failure.category,
        FailureCategory.network,
      );

      await source.dispose();
      await networkSource.dispose();
    },
  );

  test('session repository reads, observes, and clears the session', () async {
    final source = MockAuthDataSource();
    final repository = UserSessionRepositoryImpl(source);

    final observed = repository.observeSession();
    final firstChange = observed.first;

    final initial = await repository.getCurrentSession();
    expect(
      (initial as ResultSuccess<UserSession>).value.isAuthenticated,
      isFalse,
    );

    await source.signIn(
      email: 'existing@example.com',
      password: 'correct-password',
    );
    expect((await firstChange).isAuthenticated, isTrue);

    final signOut = await repository.signOut();
    expect(signOut, isA<ResultSuccess<void>>());
    final guest = await repository.getCurrentSession();
    expect(
      (guest as ResultSuccess<UserSession>).value.isAuthenticated,
      isFalse,
    );
    await source.dispose();
  });

  test('session repository maps sign-out failures', () async {
    final source = MockAuthDataSource(
      signOutFailure: AuthDataFailure.serviceUnavailable,
    );
    final repository = UserSessionRepositoryImpl(source);

    final result = await repository.signOut();
    expect(result, isA<ResultFailure<void>>());
    expect(
      (result as ResultFailure<void>).failure.category,
      FailureCategory.serviceUnavailable,
    );
    await source.dispose();
  });
}
