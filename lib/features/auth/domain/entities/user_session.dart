enum UserSessionStatus { guest, authenticated }

final class UserSession {
  const UserSession._({
    required this.status,
    required this.userId,
    this.displayName,
    this.email,
    this.authenticatedAt,
    this.expiresAt,
  });

  factory UserSession.guest({DateTime? expiresAt}) {
    _validateUtc(expiresAt, 'expiresAt');
    return UserSession._(
      status: UserSessionStatus.guest,
      userId: null,
      expiresAt: expiresAt,
    );
  }

  factory UserSession.authenticated({
    required String userId,
    String? displayName,
    String? email,
    DateTime? authenticatedAt,
    DateTime? expiresAt,
  }) {
    _validateNonBlank(userId, 'userId');
    _validateUtc(authenticatedAt, 'authenticatedAt');
    _validateUtc(expiresAt, 'expiresAt');
    return UserSession._(
      status: UserSessionStatus.authenticated,
      userId: userId,
      displayName: displayName,
      email: email,
      authenticatedAt: authenticatedAt,
      expiresAt: expiresAt,
    );
  }

  final UserSessionStatus status;
  final String? userId;
  final String? displayName;
  final String? email;
  final DateTime? authenticatedAt;
  final DateTime? expiresAt;

  bool get isAuthenticated => status == UserSessionStatus.authenticated;

  static void _validateNonBlank(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be blank.');
    }
  }

  static void _validateUtc(DateTime? value, String field) {
    if (value != null && !value.isUtc) {
      throw ArgumentError.value(value, field, 'Must be UTC.');
    }
  }
}
