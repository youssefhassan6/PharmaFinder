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

/// Sign-up screen with lightweight, non-invented form validation.
final class SignUpPage extends StatefulWidget {
  const SignUpPage({this.onSignedUp, this.onSignInRequested, super.key});

  final ValueChanged<UserSession>? onSignedUp;
  final VoidCallback? onSignInRequested;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _displayNameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    context.read<AuthCubit>().resetCommandState(AuthCommand.signUp);
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context, AuthCubit cubit, bool isLoading) {
    if (isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    unawaited(
      cubit.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _displayNameController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      appBarTitle: 'Create account',
      title: 'Join PharmaFinder',
      subtitle: 'Create an account to reserve medicines at your chosen branch.',
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            previous.signUp != current.signUp &&
            current.signUp is AsyncSuccess<UserSession>,
        listener: (context, state) {
          widget.onSignedUp?.call(
            (state.signUp as AsyncSuccess<UserSession>).data,
          );
        },
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            final cubit = context.read<AuthCubit>();
            final isLoading = state.signUp is AsyncLoading<UserSession>;
            final failure = state.failureFor(AuthCommand.signUp);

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
                      bannerKey: const Key('auth-sign-up-error'),
                      onDismiss: () =>
                          cubit.resetCommandState(AuthCommand.signUp),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    key: const Key('auth-sign-up-display-name'),
                    controller: _displayNameController,
                    enabled: !isLoading,
                    textInputAction: TextInputAction.next,
                    autofillHints: const <String>[AutofillHints.name],
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    decoration: const InputDecoration(
                      labelText: 'Display name (optional)',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthEmailField(
                    controller: _emailController,
                    enabled: !isLoading,
                    fieldKey: const Key('auth-sign-up-email'),
                    onSubmitted: (_) => _submit(context, cubit, isLoading),
                  ),
                  const SizedBox(height: 16),
                  AuthPasswordField(
                    controller: _passwordController,
                    enabled: !isLoading,
                    isNewPassword: true,
                    fieldKey: const Key('auth-sign-up-password'),
                    toggleKey: const Key('auth-sign-up-password-toggle'),
                    onSubmitted: (_) => _submit(context, cubit, isLoading),
                  ),
                  const SizedBox(height: 20),
                  AuthSubmitButton(
                    label: 'Create account',
                    loadingLabel: 'Creating account…',
                    isLoading: isLoading,
                    buttonKey: const Key('auth-sign-up-submit'),
                    onPressed: () => _submit(context, cubit, isLoading),
                  ),
                  if (widget.onSignInRequested != null)
                    TextButton(
                      key: const Key('auth-sign-up-sign-in'),
                      onPressed: isLoading ? null : widget.onSignInRequested,
                      child: const Text('Already have an account? Sign in'),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
