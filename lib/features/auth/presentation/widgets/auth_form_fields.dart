import 'package:flutter/material.dart';

/// Email field shared by the auth forms.
final class AuthEmailField extends StatelessWidget {
  const AuthEmailField({
    required this.controller,
    required this.enabled,
    required this.fieldKey,
    this.onSubmitted,
    this.textInputAction = TextInputAction.next,
  }) : super(key: null);

  final TextEditingController controller;
  final bool enabled;
  final Key fieldKey;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      autofillHints: const <String>[AutofillHints.email],
      autocorrect: false,
      onFieldSubmitted: onSubmitted,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Enter your email address.';
        }
        return null;
      },
      decoration: const InputDecoration(
        labelText: 'Email address',
        prefixIcon: Icon(Icons.mail_outline),
      ),
    );
  }
}

/// Password field with an accessible visibility toggle.
final class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    required this.controller,
    required this.enabled,
    required this.fieldKey,
    required this.toggleKey,
    this.label = 'Password',
    this.isNewPassword = false,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
  }) : super(key: null);

  final TextEditingController controller;
  final bool enabled;
  final Key fieldKey;
  final Key toggleKey;
  final String label;
  final bool isNewPassword;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: _obscured,
      textInputAction: widget.textInputAction,
      autofillHints: widget.isNewPassword
          ? const <String>[AutofillHints.newPassword]
          : const <String>[AutofillHints.password],
      autocorrect: false,
      enableSuggestions: false,
      onFieldSubmitted: widget.onSubmitted,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Enter your password.';
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          key: widget.toggleKey,
          tooltip: _obscured ? 'Show password' : 'Hide password',
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: widget.enabled
              ? () => setState(() => _obscured = !_obscured)
              : null,
        ),
      ),
    );
  }
}
