import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/features/auth/domain/entities/auth_requests.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/domain/repositories/user_session_repository.dart';

import '../fixtures/auth_fakes.dart';

void main() {
  test('creates valid guest and authenticated sessions', () {
    final guest = UserSession.guest();
    final authenticated = UserSession.authenticated(
      userId: 'user-1',
      email: 'person@example.com',
      authenticatedAt: authFixtureNow,
    );

    expect(guest.status, UserSessionStatus.guest);
    expect(guest.userId, isNull);
    expect(authenticated.isAuthenticated, isTrue);
    expect(authenticated.userId, 'user-1');
  });

  test('rejects blank identities and non-UTC session timestamps', () {
    expect(() => UserSession.authenticated(userId: '  '), throwsArgumentError);
    expect(
      () => UserSession.authenticated(
        userId: 'user-1',
        authenticatedAt: DateTime(2026, 1, 1),
      ),
      throwsArgumentError,
    );
  });

  test('auth requests keep credential input at the auth boundary', () {
    final signUp = SignUpRequest(
      email: 'new@example.com',
      password: 'secret',
      displayName: 'New User',
    );
    final signIn = SignInRequest(
      email: 'existing@example.com',
      password: 'correct-password',
    );
    final reset = PasswordResetRequest(email: 'existing@example.com');

    expect(signUp.password, 'secret');
    expect(signIn.password, 'correct-password');
    expect(reset.email, 'existing@example.com');
  });

  test('fake session repository emits sign-out state', () async {
    final repository = FakeUserSessionRepository(
      initialSession: UserSession.authenticated(userId: 'user-1'),
    );
    final observed = <UserSession>[];
    final subscription = repository.observeSession().listen(observed.add);

    await repository.signOut();

    expect(observed.single.status, UserSessionStatus.guest);
    expect(repository, isA<UserSessionRepository>());
    await subscription.cancel();
    await repository.dispose();
  });
}
