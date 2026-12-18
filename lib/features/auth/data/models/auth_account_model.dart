import 'auth_session_model.dart';

/// Data-layer account record.
///
/// Credentials stay inside the auth data layer and are never mapped into a
/// domain model or returned through a repository result.
final class AuthAccountModel {
  const AuthAccountModel({
    required this.email,
    required this.password,
    required this.userId,
    this.displayName,
  });

  final String email;
  final String password;
  final String userId;
  final String? displayName;

  AuthSessionModel toSession({DateTime? authenticatedAt}) {
    return AuthSessionModel.authenticated(
      userId: userId,
      displayName: displayName,
      email: email,
      authenticatedAt: authenticatedAt,
    );
  }
}
