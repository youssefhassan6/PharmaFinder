# Authentication feature

Feature-owned implementation of the auth contracts in
`docs/INTEGRATION_CONTRACTS.md`. It is deterministic and mock-only: no Firebase,
network, or platform authentication provider is used.

## What is included

- **Data**: `AuthDataSource`, `MockAuthDataSource`, demo accounts, auth data
  models, and repository implementations that map internal failures to the
  shared `Result`/`Failure` vocabulary.
- **Domain**: `SignIn`, `SignUp`, `RequestPasswordReset`, `SignOut`,
  `GetCurrentSession`, and `ObserveSession` over the existing repository
  interfaces. Existing domain contracts were not changed.
- **Presentation**: one app-wide `AuthCubit` with independent immutable states
  for session, sign-in, sign-up, password reset, and sign-out; responsive
  sign-in, sign-up, forgot-password, and basic customer profile screens; form
  validation; and user-friendly inline errors.
- **Access support**: `AuthSessionGate` for protected screens and
  `ProtectedActionGate` for protected in-screen actions. Guests can browse
  public screens that do not use these gates.
- **Tests**: unit tests for data, domain, and cubit behavior and widget tests
  for all screens and gates.

This feature imports only `core/`, `shared/`, and its own layers. It does not
modify global dependency injection, global routing, or any shared file.

## Compose the feature

There is deliberately no feature DI file and no router change. The composition
root owns the instances.

### 1. Build and provide one app-wide `AuthCubit`

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharma_finder/features/auth/auth_contracts.dart';
import 'package:pharma_finder/features/auth/data/datasources/mock_auth_data_source.dart';
import 'package:pharma_finder/features/auth/data/repositories/authentication_repository_impl.dart';
import 'package:pharma_finder/features/auth/data/repositories/user_session_repository_impl.dart';
import 'package:pharma_finder/features/auth/domain/usecases/get_current_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/observe_session.dart';
import 'package:pharma_finder/features/auth/domain/usecases/request_password_reset.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_in.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_out.dart';
import 'package:pharma_finder/features/auth/domain/usecases/sign_up.dart';
import 'package:pharma_finder/features/auth/presentation/cubit/auth_cubit.dart';

final dataSource = MockAuthDataSource(); // use latency for a visible demo loader
final authRepository = AuthenticationRepositoryImpl(dataSource);
final sessionRepository = UserSessionRepositoryImpl(dataSource);

final authCubit = AuthCubit(
  getCurrentSession: GetCurrentSession(sessionRepository),
  observeSession: ObserveSession(sessionRepository),
  signIn: SignIn(authRepository),
  signUp: SignUp(authRepository),
  requestPasswordReset: RequestPasswordReset(authRepository),
  signOut: SignOut(sessionRepository),
)..initialize();

runApp(
  BlocProvider.value(
    value: authCubit,
    child: const PharmaFinderApp(), // or your router-bearing app widget
  ),
);
```

Use `BlocProvider.value` (not `create`) so the composition root keeps ownership
of the cubit. Call `authCubit.close()` when the app shuts down, and
`dataSource.dispose()` to close the session stream.

If the composition root uses GetIt, register the same objects there; this
feature does not call `core/di/injection.dart` itself.

### 2. Register proposed routes

Route paths are proposed only — no router file was modified. Add them where
routes are composed:

```dart
GoRoute(
  path: '/auth/sign-in',
  name: 'auth-sign-in',
  builder: (context, state) => SignInPage(
    onSignedIn: (_) => context.go('/'),
    onSignUpRequested: () => context.go('/auth/sign-up'),
    onForgotPasswordRequested: () => context.go('/auth/forgot-password'),
  ),
),
GoRoute(
  path: '/auth/sign-up',
  name: 'auth-sign-up',
  builder: (context, state) => SignUpPage(
    onSignedUp: (_) => context.go('/'),
    onSignInRequested: () => context.go('/auth/sign-in'),
  ),
),
GoRoute(
  path: '/auth/forgot-password',
  name: 'auth-forgot-password',
  builder: (context, state) => PasswordResetPage(
    onBackToSignIn: () => context.go('/auth/sign-in'),
  ),
),
GoRoute(
  path: '/profile',
  name: 'profile',
  builder: (context, state) => CustomerProfilePage(
    onSignInRequested: () => context.go('/auth/sign-in'),
  ),
),
```

The pages never import `go_router`; all navigation is through these callbacks.

### 3. Guest browsing and protected actions

- Public screens (for example medicine search and pharmacy browsing) should
  not be wrapped by an auth gate. Guests may browse them freely.
- Wrap protected screens with `AuthSessionGate`:
  ```dart
  AuthSessionGate(
    authenticatedBuilder: (context, session) => const ProtectedScreen(),
    onSignInRequested: () => context.go('/auth/sign-in'),
  )
  ```
- Wrap a single protected action with `ProtectedActionGate`:
  ```dart
  ProtectedActionGate(
    onSignInRequested: () => context.go('/auth/sign-in'),
    child: FilledButton(
      onPressed: () => createReservation(),
      child: const Text('Reserve'),
    ),
  )
  ```
- UI gates are a convenience, not a security boundary. Reservation and other
  protected repositories must still require an authenticated session.

### 4. Read-only session access for other features

Other features may import `package:pharma_finder/features/auth/auth_contracts.dart`
for `UserSession`, `UserSessionRepository`, `GetCurrentSession`, and
`ObserveSession`. They must not import auth data or presentation layers and must
not use `AuthCubit`.

## Demo data

- Sign in: `existing@example.com` / `correct-password`.
- Any other non-empty email/password can be registered through sign-up.
- `MockAuthDataSource(latency: Duration(milliseconds: 500))` makes loading
  states visible in a demo; tests use `Duration.zero`.

## Screen behavior

- Each form validates required fields locally and again at the use-case
  boundary. No password-strength or email-format policy is invented.
- Passwords are never stored in a domain model or surfaced in a result.
- Password reset always reports success for a non-blank email and does not
  reveal whether the account exists.
- Sign-up returns an authenticated session immediately, matching the existing
  command contract.
- Session changes are observed, so sign-out from one screen updates all gated
  screens.
- Profile is read-only because no profile-update contract exists.

Stable widget keys:

| Key | Meaning |
| --- | --- |
| `auth-sign-in-email` / `auth-sign-in-password` | Sign-in fields |
| `auth-sign-in-submit` / `auth-sign-in-error` | Sign-in action / error |
| `auth-sign-up-email` / `auth-sign-up-password` / `auth-sign-up-submit` / `auth-sign-up-error` | Sign-up flow |
| `auth-password-reset-email` / `auth-password-reset-submit` / `auth-password-reset-success` / `auth-password-reset-error` | Reset flow |
| `auth-profile-guest` / `auth-profile-authenticated` / `auth-profile-sign-out` | Profile states |
| `auth-session-loading` / `auth-session-error` / `auth-session-guest` / `auth-session-authenticated` | Session gate states |
| `auth-protected-guest` / `auth-protected-sign-in` | Protected action gate |

## Assumptions and unresolved requirements

- Invalid credentials use `FailureCategory.unauthorized` with code
  `auth.invalid_credentials`, matching the provided auth fixture. The shared
  vocabulary has no dedicated credentials category.
- No session-expiry timer, remember-me, MFA, rate limiting, email verification,
  or credential persistence is implemented.
- The mock treats email addresses as case-sensitive after trimming; a real
  provider may canonicalize them differently.
- This feature is in-memory and resets on app restart.
- Auth routes do not exist in `INTEGRATION_CONTRACTS.md`; the paths above are
  proposals for the maintainer.

## Verification

From the repository root:

```text
dart format lib/features/auth test/features/auth
flutter analyze
flutter test
```
