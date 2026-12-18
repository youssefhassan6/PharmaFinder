import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/user_session.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/auth_form_fields.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_submit_button.dart';

/// Sign-in screen.
///
/// The app-level [AuthCubit] must be provided above this widget. Navigation is
/// expressed through callbacks so the feature never imports the router.
final class SignInPage extends StatefulWidget {
  const SignInPage({
    this.onSignedIn,
    this.onSignUpRequested,
    this.onForgotPasswordRequested,
    super.key,
  });

  final ValueChanged<UserSession>? onSignedIn;
  final VoidCallback? onSignUpRequested;
  final VoidCallback? onForgotPasswordRequested;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    context.read<AuthCubit>().resetCommandState(AuthCommand.signIn);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context, AuthCubit cubit, bool isLoading) {
    if (isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    unawaited(
      cubit.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Sign in to manage your reservations and profile.',
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            previous.signIn != current.signIn &&
            current.signIn is AsyncSuccess<UserSession>,
        listener: (context, state) {
          widget.onSignedIn?.call(
            (state.signIn as AsyncSuccess<UserSession>).data,
          );
        },
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            final cubit = context.read<AuthCubit>();
            final isLoading = state.signIn is AsyncLoading<UserSession>;
            final failure = state.failureFor(AuthCommand.signIn);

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
                      bannerKey: const Key('auth-sign-in-error'),
                      onDismiss: () =>
                          cubit.resetCommandState(AuthCommand.signIn),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AuthEmailField(
                    controller: _emailController,
                    enabled: !isLoading,
                    fieldKey: const Key('auth-sign-in-email'),
                    onSubmitted: (value) => _submit(context, cubit, isLoading),
                  ),
                  const SizedBox(height: 16),
                  AuthPasswordField(
                    controller: _passwordController,
                    enabled: !isLoading,
                    fieldKey: const Key('auth-sign-in-password'),
                    toggleKey: const Key('auth-sign-in-password-toggle'),
                    onSubmitted: (value) => _submit(context, cubit, isLoading),
                  ),
                  const SizedBox(height: 20),
                  AuthSubmitButton(
                    label: 'Sign in',
                    loadingLabel: 'Signing in…',
                    isLoading: isLoading,
                    buttonKey: const Key('auth-sign-in-submit'),
                    onPressed: () => _submit(context, cubit, isLoading),
                  ),
                  if (widget.onForgotPasswordRequested != null ||
                      widget.onSignUpRequested != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 4,
                      children: <Widget>[
                        if (widget.onForgotPasswordRequested != null)
                          TextButton(
                            key: const Key('auth-sign-in-forgot'),
                            onPressed: isLoading
                                ? null
                                : widget.onForgotPasswordRequested,
                            child: const Text('Forgot password?'),
                          ),
                        if (widget.onSignUpRequested != null)
                          TextButton(
                            key: const Key('auth-sign-in-sign-up'),
                            onPressed: isLoading
                                ? null
                                : widget.onSignUpRequested,
                            child: const Text('Create account'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
