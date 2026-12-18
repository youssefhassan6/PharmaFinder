import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/features/auth/data/datasources/mock_auth_data_source.dart';
import 'package:pharma_finder/features/auth/data/models/auth_session_model.dart';

void main() {
  test('signs in the deterministic demo account', () async {
    final source = MockAuthDataSource();

    final session = await source.signIn(
      email: 'existing@example.com',
      password: 'correct-password',
    );

    expect(session.isAuthenticated, isTrue);
    expect(session.userId, 'user-0');
    expect(session.email, 'existing@example.com');
    expect(session.authenticatedAt, DateTime.utc(2026, 1, 1, 12));
    await source.dispose();
  });

  test(
    'rejects invalid credentials without distinguishing unknown accounts',
    () async {
      final source = MockAuthDataSource();

      await expectLater(
        source.signIn(email: 'existing@example.com', password: 'wrong'),
        throwsA(
          isA<AuthDataException>().having(
            (error) => error.kind,
            'kind',
            AuthDataFailure.invalidCredentials,
          ),
        ),
      );
      await expectLater(
        source.signIn(email: 'missing@example.com', password: 'anything'),
        throwsA(
          isA<AuthDataException>().having(
            (error) => error.kind,
            'kind',
            AuthDataFailure.invalidCredentials,
          ),
        ),
      );
      await source.dispose();
    },
  );

  test('creates an account and publishes the authenticated session', () async {
    final source = MockAuthDataSource();
    final emissions = <AuthSessionModel>[];
    final subscription = source.observeSession().listen(emissions.add);

    final session = await source.signUp(
      email: '  new@example.com  ',
      password: 'password',
      displayName: '  New Customer  ',
    );

    expect(session.userId, 'user-1');
    expect(session.email, 'new@example.com');
    expect(session.displayName, 'New Customer');
    expect(emissions, hasLength(1));
    expect(emissions.single.userId, 'user-1');
    await subscription.cancel();
    await source.dispose();
  });

  test('rejects duplicate accounts', () async {
    final source = MockAuthDataSource();

    await expectLater(
      source.signUp(email: 'existing@example.com', password: 'password'),
      throwsA(
        isA<AuthDataException>().having(
          (error) => error.kind,
          'kind',
          AuthDataFailure.conflict,
        ),
      ),
    );
    await source.dispose();
  });

  test(
    'password reset succeeds for unknown accounts and honors failures',
    () async {
      final source = MockAuthDataSource();
      await source.requestPasswordReset(email: 'missing@example.com');

      final failing = MockAuthDataSource(
        passwordResetFailure: AuthDataFailure.network,
      );
      await expectLater(
        failing.requestPasswordReset(email: 'existing@example.com'),
        throwsA(
          isA<AuthDataException>().having(
            (error) => error.kind,
            'kind',
            AuthDataFailure.network,
          ),
        ),
      );

      await source.dispose();
      await failing.dispose();
    },
  );

  test(
    'starts as guest and emits session changes including sign-out',
    () async {
      final source = MockAuthDataSource();
      final emissions = <AuthSessionModel>[];
      final subscription = source.observeSession().listen(emissions.add);

      final current = await source.getCurrentSession();
      expect(current.isAuthenticated, isFalse);
      expect(current.userId, isNull);

      await source.signIn(
        email: 'existing@example.com',
        password: 'correct-password',
      );
      await source.signOut();

      expect(emissions.map((session) => session.isAuthenticated), <bool>[
        true,
        false,
      ]);
      final afterSignOut = await source.getCurrentSession();
      expect(afterSignOut.isAuthenticated, isFalse);
      await subscription.cancel();
      await source.dispose();
    },
  );

  test('injected session and sign-out failures are observable', () async {
    final getFailing = MockAuthDataSource(
      getSessionFailure: AuthDataFailure.network,
    );
    final signOutFailing = MockAuthDataSource(
      signOutFailure: AuthDataFailure.serviceUnavailable,
    );

    await expectLater(
      getFailing.getCurrentSession(),
      throwsA(isA<AuthDataException>()),
    );
    await expectLater(
      signOutFailing.signOut(),
      throwsA(isA<AuthDataException>()),
    );

    await getFailing.dispose();
    await signOutFailing.dispose();
  });
}
