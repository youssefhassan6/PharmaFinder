import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

/// Wraps a protected action so guests see a sign-in prompt instead.
///
/// This is a UX guard only. The authoritative repository/backend must still
/// enforce authorization for the underlying operation.
final class ProtectedActionGate extends StatelessWidget {
  const ProtectedActionGate({
    required this.child,
    this.onSignInRequested,
    this.message = 'Sign in to continue.',
    super.key,
  });

  final Widget child;
  final VoidCallback? onSignInRequested;
  final String message;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state.isAuthenticated) return child;
        if (state.isSessionLoading) {
          return const Center(
            key: Key('auth-protected-loading'),
            child: CircularProgressIndicator(),
          );
        }

        final theme = Theme.of(context);
        return Container(
          key: const Key('auth-protected-guest'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.lock_outline,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (onSignInRequested != null) ...<Widget>[
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('auth-protected-sign-in'),
                  onPressed: onSignInRequested,
                  child: const Text('Sign in'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
