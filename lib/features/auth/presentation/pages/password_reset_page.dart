import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/auth_form_fields.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_submit_button.dart';

/// Forgot-password screen.
///
/// Success copy deliberately does not reveal whether an account exists.
final class PasswordResetPage extends StatefulWidget {
  const PasswordResetPage({this.onBackToSignIn, super.key});

  final VoidCallback? onBackToSignIn;

  @override
  State<PasswordResetPage> createState() => _PasswordResetPageState();
}

class _PasswordResetPageState extends State<PasswordResetPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    context.read<AuthCubit>().resetCommandState(AuthCommand.passwordReset);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context, AuthCubit cubit, bool isLoading) {
    if (isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    unawaited(cubit.requestPasswordReset(email: _emailController.text));
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      appBarTitle: 'Reset password',
      title: 'Forgot your password?',
      subtitle: 'Enter your email and we will send reset instructions.',
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          if (state.passwordReset is AsyncSuccess<void>) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const AuthSuccessBanner(
                  message:
                      'If an account exists for that email, reset instructions have been sent.',
                  bannerKey: Key('auth-password-reset-success'),
                ),
                if (widget.onBackToSignIn != null) ...<Widget>[
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('auth-password-reset-back'),
                    onPressed: widget.onBackToSignIn,
                    child: const Text('Back to sign in'),
                  ),
                ],
              ],
            );
          }

          final cubit = context.read<AuthCubit>();
          final isLoading = state.passwordReset is AsyncLoading<void>;
          final failure = state.failureFor(AuthCommand.passwordReset);

          return Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (failure != null) ...<Widget>[
                  AuthFailureBanner(
                    failure: failure,
                    bannerKey: const Key('auth-password-reset-error'),
                    onDismiss: () =>
                        cubit.resetCommandState(AuthCommand.passwordReset),
                  ),
                  const SizedBox(height: 12),
                ],
                AuthEmailField(
                  controller: _emailController,
                  enabled: !isLoading,
                  fieldKey: const Key('auth-password-reset-email'),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(context, cubit, isLoading),
                ),
                const SizedBox(height: 20),
                AuthSubmitButton(
                  label: 'Send reset instructions',
                  loadingLabel: 'Sending…',
                  isLoading: isLoading,
                  buttonKey: const Key('auth-password-reset-submit'),
                  onPressed: () => _submit(context, cubit, isLoading),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
