import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/user_session.dart';

/// Identifies one of the independent command states in [AuthState].
enum AuthCommand { signIn, signUp, passwordReset, signOut }

/// Immutable auth/session state.
///
/// Session observation and each auth command have their own [AsyncState] so a
/// sign-in failure cannot leak into the sign-up screen and vice versa.
final class AuthState {
  const AuthState({
    this.session = const AsyncInitial<UserSession>(),
    this.signIn = const AsyncInitial<UserSession>(),
    this.signUp = const AsyncInitial<UserSession>(),
    this.passwordReset = const AsyncInitial<void>(),
    this.signOut = const AsyncInitial<void>(),
  });

  final AsyncState<UserSession> session;
  final AsyncState<UserSession> signIn;
  final AsyncState<UserSession> signUp;
  final AsyncState<void> passwordReset;
  final AsyncState<void> signOut;

  UserSession? get currentSession {
    final current = session;
    return current is AsyncSuccess<UserSession> ? current.data : null;
  }

  bool get isAuthenticated => currentSession?.isAuthenticated ?? false;

  /// A loaded session with no authenticated identity is the guest/empty state.
  bool get isGuest {
    final current = session;
    return current is AsyncSuccess<UserSession> &&
        !current.data.isAuthenticated;
  }

  bool get isSessionLoading =>
      session is AsyncInitial<UserSession> ||
      session is AsyncLoading<UserSession>;

  bool get isBusy =>
      signIn is AsyncLoading<UserSession> ||
      signUp is AsyncLoading<UserSession> ||
      passwordReset is AsyncLoading<void> ||
      signOut is AsyncLoading<void>;

  bool isLoading(AuthCommand command) {
    return switch (command) {
      AuthCommand.signIn => signIn is AsyncLoading<UserSession>,
      AuthCommand.signUp => signUp is AsyncLoading<UserSession>,
      AuthCommand.passwordReset => passwordReset is AsyncLoading<void>,
      AuthCommand.signOut => signOut is AsyncLoading<void>,
    };
  }

  Failure? failureFor(AuthCommand command) {
    return switch (command) {
      AuthCommand.signIn => _failureOf<UserSession>(signIn),
      AuthCommand.signUp => _failureOf<UserSession>(signUp),
      AuthCommand.passwordReset => _failureOf<void>(passwordReset),
      AuthCommand.signOut => _failureOf<void>(signOut),
    };
  }

  bool isSuccess(AuthCommand command) {
    return switch (command) {
      AuthCommand.signIn => signIn is AsyncSuccess<UserSession>,
      AuthCommand.signUp => signUp is AsyncSuccess<UserSession>,
      AuthCommand.passwordReset => passwordReset is AsyncSuccess<void>,
      AuthCommand.signOut => signOut is AsyncSuccess<void>,
    };
  }

  AuthState copyWith({
    AsyncState<UserSession>? session,
    AsyncState<UserSession>? signIn,
    AsyncState<UserSession>? signUp,
    AsyncState<void>? passwordReset,
    AsyncState<void>? signOut,
  }) {
    return AuthState(
      session: session ?? this.session,
      signIn: signIn ?? this.signIn,
      signUp: signUp ?? this.signUp,
      passwordReset: passwordReset ?? this.passwordReset,
      signOut: signOut ?? this.signOut,
    );
  }

  static Failure? _failureOf<T>(AsyncState<T> state) =>
      state is AsyncFailure<T> ? state.failure : null;
}
