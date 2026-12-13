final class SignUpRequest {
  SignUpRequest({
    required this.email,
    required this.password,
    this.displayName,
  }) {
    _validateNonBlank(email, 'email');
    _validateNonBlank(password, 'password');
  }

  final String email;
  final String password;
  final String? displayName;
}

final class SignInRequest {
  SignInRequest({required this.email, required this.password}) {
    _validateNonBlank(email, 'email');
    _validateNonBlank(password, 'password');
  }

  final String email;
  final String password;
}

final class PasswordResetRequest {
  PasswordResetRequest({required this.email}) {
    _validateNonBlank(email, 'email');
  }

  final String email;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
