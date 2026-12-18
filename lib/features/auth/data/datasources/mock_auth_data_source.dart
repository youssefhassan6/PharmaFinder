import 'dart:async';

import '../models/auth_account_model.dart';
import '../models/auth_session_model.dart';
import 'auth_data_source.dart';
import 'demo_auth_accounts.dart';

/// Feature-owned failure kinds used by the deterministic mock.
///
/// These are mapped to the shared [Failure] vocabulary by the repositories.
enum AuthDataFailure {
  conflict,
  invalidCredentials,
  validation,
  network,
  serviceUnavailable,
  unauthenticated,
}

/// Internal data-source exception. It never leaves the data layer.
final class AuthDataException implements Exception {
  const AuthDataException(this.kind);

  final AuthDataFailure kind;
}

/// Deterministic in-memory auth source for demo execution and tests.
///
/// No network, Firebase, or platform authentication service is contacted.
final class MockAuthDataSource implements AuthDataSource {
  MockAuthDataSource({
    List<AuthAccountModel>? accounts,
    AuthSessionModel? initialSession,
    DateTime? now,
    this.latency = Duration.zero,
    this.signUpFailure,
    this.signInFailure,
    this.passwordResetFailure,
    this.getSessionFailure,
    this.signOutFailure,
  }) : _now = now ?? DateTime.utc(2026, 1, 1, 12),
       _accounts = <String, AuthAccountModel>{
         for (final account in accounts ?? demoAuthAccounts)
           account.email: account,
       },
       _session = initialSession ?? const AuthSessionModel.guest(),
       _controller = StreamController<AuthSessionModel>.broadcast(sync: true);

  final DateTime _now;
  final Map<String, AuthAccountModel> _accounts;
  AuthSessionModel _session;
  final StreamController<AuthSessionModel> _controller;

  /// Optional simulated delay for demo loading states. Defaults to zero.
  final Duration latency;

  /// Injectable failures make error states reproducible without a backend.
  final AuthDataFailure? signUpFailure;
  final AuthDataFailure? signInFailure;
  final AuthDataFailure? passwordResetFailure;
  final AuthDataFailure? getSessionFailure;
  final AuthDataFailure? signOutFailure;

  int _nextUserId = 1;

  @override
  Future<AuthSessionModel> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    await _delay();
    _throwIf(signUpFailure);

    final normalizedEmail = email.trim();
    final normalizedDisplayName = displayName?.trim();
    if (normalizedEmail.isEmpty || password.trim().isEmpty) {
      throw const AuthDataException(AuthDataFailure.validation);
    }
    if (_accounts.containsKey(normalizedEmail)) {
      throw const AuthDataException(AuthDataFailure.conflict);
    }

    final account = AuthAccountModel(
      email: normalizedEmail,
      password: password,
      userId: _generateUserId(),
      displayName:
          (normalizedDisplayName == null || normalizedDisplayName.isEmpty)
          ? null
          : normalizedDisplayName,
    );
    _accounts[normalizedEmail] = account;
    _publish(account.toSession(authenticatedAt: _now));
    return _session;
  }

  @override
  Future<AuthSessionModel> signIn({
    required String email,
    required String password,
  }) async {
    await _delay();
    _throwIf(signInFailure);

    final account = _accounts[email.trim()];
    if (account == null || account.password != password) {
      throw const AuthDataException(AuthDataFailure.invalidCredentials);
    }
    _publish(account.toSession(authenticatedAt: _now));
    return _session;
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    await _delay();
    _throwIf(passwordResetFailure);
    if (email.trim().isEmpty) {
      throw const AuthDataException(AuthDataFailure.validation);
    }
    // Always succeeds: the mock never reveals whether the account exists.
  }

  @override
  Future<AuthSessionModel> getCurrentSession() async {
    await _delay();
    _throwIf(getSessionFailure);
    return _session;
  }

  @override
  Stream<AuthSessionModel> observeSession() => _controller.stream;

  @override
  Future<void> signOut() async {
    await _delay();
    _throwIf(signOutFailure);
    _publish(const AuthSessionModel.guest());
  }

  @override
  Future<void> dispose() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  Future<void> _delay() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  void _throwIf(AuthDataFailure? failure) {
    if (failure != null) {
      throw AuthDataException(failure);
    }
  }

  void _publish(AuthSessionModel session) {
    _session = session;
    if (!_controller.isClosed) {
      _controller.add(session);
    }
  }

  String _generateUserId() {
    while (_accounts.values.any(
      (account) => account.userId == 'user-$_nextUserId',
    )) {
      _nextUserId++;
    }
    return 'user-${_nextUserId++}';
  }
}
