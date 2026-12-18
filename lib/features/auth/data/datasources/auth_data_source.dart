import '../models/auth_session_model.dart';

/// Feature-owned contract for the auth data boundary.
///
/// A future approved adapter can implement this without changing the domain
/// repository contracts or any presentation code.
abstract interface class AuthDataSource {
  Future<AuthSessionModel> signUp({
    required String email,
    required String password,
    String? displayName,
  });

  Future<AuthSessionModel> signIn({
    required String email,
    required String password,
  });

  Future<void> requestPasswordReset({required String email});

  Future<AuthSessionModel> getCurrentSession();

  Stream<AuthSessionModel> observeSession();

  Future<void> signOut();

  Future<void> dispose();
}
