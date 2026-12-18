import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/user_session.dart';
import '../../domain/usecases/get_current_session.dart';
import '../../domain/usecases/observe_session.dart';
import '../../domain/usecases/request_password_reset.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/sign_up.dart';
import 'auth_state.dart';

/// App-level auth/session coordinator.
///
/// It talks only to auth use cases. Session changes arrive through the
/// repository stream, never through another Cubit.
final class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required GetCurrentSession getCurrentSession,
    required ObserveSession observeSession,
    required SignIn signIn,
    required SignUp signUp,
    required RequestPasswordReset requestPasswordReset,
    required SignOut signOut,
  }) : _getCurrentSession = getCurrentSession,
       _observeSession = observeSession,
       _signIn = signIn,
       _signUp = signUp,
       _requestPasswordReset = requestPasswordReset,
       _signOut = signOut,
       super(const AuthState());

  final GetCurrentSession _getCurrentSession;
  final ObserveSession _observeSession;
  final SignIn _signIn;
  final SignUp _signUp;
  final RequestPasswordReset _requestPasswordReset;
  final SignOut _signOut;

  StreamSubscription<UserSession>? _sessionSubscription;
  bool _initialized = false;

  /// Loads the current session and then observes authoritative changes.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    emit(state.copyWith(session: const AsyncLoading<UserSession>()));

    final result = await _getCurrentSession();
    if (isClosed) return;

    result.fold(
      onSuccess: (session) {
        emit(state.copyWith(session: AsyncSuccess<UserSession>(session)));
        _startObserving();
      },
      onFailure: (failure) {
        // Allow a retry after a failed initial load.
        _initialized = false;
        emit(state.copyWith(session: AsyncFailure<UserSession>(failure)));
      },
    );
  }

  void _startObserving() {
    _sessionSubscription ??= _observeSession().listen(
      (session) {
        if (!isClosed) {
          emit(state.copyWith(session: AsyncSuccess<UserSession>(session)));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!isClosed) {
          emit(
            state.copyWith(
              session: const AsyncFailure<UserSession>(
                Failure(
                  'Session updates are unavailable. Please try again.',
                  code: 'auth.session_stream_unavailable',
                  category: FailureCategory.serviceUnavailable,
                ),
              ),
            ),
          );
        }
      },
    );
  }

  Future<void> signIn({required String email, required String password}) async {
    if (state.signIn is AsyncLoading<UserSession>) return;
    emit(state.copyWith(signIn: const AsyncLoading<UserSession>()));

    final result = await _signIn(email: email, password: password);
    if (isClosed) return;

    result.fold(
      onSuccess: (session) {
        emit(
          state.copyWith(
            signIn: AsyncSuccess<UserSession>(session),
            session: AsyncSuccess<UserSession>(session),
          ),
        );
      },
      onFailure: (failure) {
        emit(state.copyWith(signIn: AsyncFailure<UserSession>(failure)));
      },
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (state.signUp is AsyncLoading<UserSession>) return;
    emit(state.copyWith(signUp: const AsyncLoading<UserSession>()));

    final result = await _signUp(
      email: email,
      password: password,
      displayName: displayName,
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (session) {
        emit(
          state.copyWith(
            signUp: AsyncSuccess<UserSession>(session),
            session: AsyncSuccess<UserSession>(session),
          ),
        );
      },
      onFailure: (failure) {
        emit(state.copyWith(signUp: AsyncFailure<UserSession>(failure)));
      },
    );
  }

  Future<void> requestPasswordReset({required String email}) async {
    if (state.passwordReset is AsyncLoading<void>) return;
    emit(state.copyWith(passwordReset: const AsyncLoading<void>()));

    final result = await _requestPasswordReset(email: email);
    if (isClosed) return;

    result.fold(
      onSuccess: (_) {
        emit(state.copyWith(passwordReset: const AsyncSuccess<void>(null)));
      },
      onFailure: (failure) {
        emit(state.copyWith(passwordReset: AsyncFailure<void>(failure)));
      },
    );
  }

  Future<void> signOut() async {
    if (state.signOut is AsyncLoading<void>) return;
    emit(state.copyWith(signOut: const AsyncLoading<void>()));

    final result = await _signOut();
    if (isClosed) return;

    result.fold(
      onSuccess: (_) {
        emit(
          state.copyWith(
            signOut: const AsyncSuccess<void>(null),
            session: AsyncSuccess<UserSession>(UserSession.guest()),
          ),
        );
      },
      onFailure: (failure) {
        emit(state.copyWith(signOut: AsyncFailure<void>(failure)));
      },
    );
  }

  /// Clears stale feedback when an auth screen opens or a user dismisses it.
  void resetCommandState([AuthCommand? command]) {
    if (command == null) {
      emit(
        state.copyWith(
          signIn: const AsyncInitial<UserSession>(),
          signUp: const AsyncInitial<UserSession>(),
          passwordReset: const AsyncInitial<void>(),
          signOut: const AsyncInitial<void>(),
        ),
      );
      return;
    }

    switch (command) {
      case AuthCommand.signIn:
        emit(state.copyWith(signIn: const AsyncInitial<UserSession>()));
      case AuthCommand.signUp:
        emit(state.copyWith(signUp: const AsyncInitial<UserSession>()));
      case AuthCommand.passwordReset:
        emit(state.copyWith(passwordReset: const AsyncInitial<void>()));
      case AuthCommand.signOut:
        emit(state.copyWith(signOut: const AsyncInitial<void>()));
    }
  }

  @override
  Future<void> close() async {
    await _sessionSubscription?.cancel();
    return super.close();
  }
}
