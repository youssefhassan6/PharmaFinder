import '../../domain/entities/user_session.dart';

/// Data-layer representation of session identity state.
///
/// It contains no credentials or tokens. [toDomain] is the only translation
/// point into the shared [UserSession] contract.
final class AuthSessionModel {
  const AuthSessionModel.guest({this.expiresAt})
    : isAuthenticated = false,
      userId = null,
      displayName = null,
      email = null,
      authenticatedAt = null;

  const AuthSessionModel.authenticated({
    required this.userId,
    this.displayName,
    this.email,
    this.authenticatedAt,
    this.expiresAt,
  }) : isAuthenticated = true;

  final bool isAuthenticated;
  final String? userId;
  final String? displayName;
  final String? email;
  final DateTime? authenticatedAt;
  final DateTime? expiresAt;

  UserSession toDomain() {
    if (!isAuthenticated) {
      return UserSession.guest(expiresAt: expiresAt);
    }
    return UserSession.authenticated(
      userId: userId!,
      displayName: displayName,
      email: email,
      authenticatedAt: authenticatedAt,
      expiresAt: expiresAt,
    );
  }
}
