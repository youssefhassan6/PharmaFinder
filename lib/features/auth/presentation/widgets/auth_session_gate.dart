import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/user_session.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

/// Route-level gate with loading, error, guest, and authenticated states.
///
/// Public screens do not need this gate. It is for protected screens and for
/// screens that intentionally show different content to guests.
final class AuthSessionGate extends StatefulWidget {
  const AuthSessionGate({
    required this.authenticatedBuilder,
    this.guestBuilder,
    this.onSignInRequested,
    this.loadingBuilder,
    super.key,
  });

  final Widget Function(BuildContext context, UserSession session)
  authenticatedBuilder;
  final WidgetBuilder? guestBuilder;
  final VoidCallback? onSignInRequested;
  final WidgetBuilder? loadingBuilder;

  @override
  State<AuthSessionGate> createState() => _AuthSessionGateState();
}

class _AuthSessionGateState extends State<AuthSessionGate> {
  @override
  void initState() {
    super.initState();
    // `read` does not subscribe; initialization is idempotent in AuthCubit.
    unawaited(context.read<AuthCubit>().initialize());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state.isSessionLoading) {
          return KeyedSubtree(
            key: const Key('auth-session-loading'),
            child:
                widget.loadingBuilder?.call(context) ??
                const Center(child: CircularProgressIndicator()),
          );
        }

        final session = state.session;
        if (session is AsyncFailure<UserSession>) {
          return KeyedSubtree(
            key: const Key('auth-session-error'),
            child: _SessionError(failure: session.failure),
          );
        }

        if (session is AsyncSuccess<UserSession>) {
          final value = session.data;
          if (value.isAuthenticated) {
            return KeyedSubtree(
              key: const Key('auth-session-authenticated'),
              child: widget.authenticatedBuilder(context, value),
            );
          }
          return KeyedSubtree(
            key: const Key('auth-session-guest'),
            child:
                widget.guestBuilder?.call(context) ??
                _GuestView(onSignInRequested: widget.onSignInRequested),
          );
        }

        return const KeyedSubtree(
          key: Key('auth-session-loading'),
          child: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

final class _SessionError extends StatelessWidget {
  const _SessionError({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              'We could not restore your session.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(failure.message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('auth-session-retry'),
              onPressed: () =>
                  unawaited(context.read<AuthCubit>().initialize()),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

final class _GuestView extends StatelessWidget {
  const _GuestView({this.onSignInRequested});

  final VoidCallback? onSignInRequested;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.person_outline,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Sign in required',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: const Text(
                'This area is available to signed-in customers.',
                textAlign: TextAlign.center,
              ),
            ),
            if (onSignInRequested != null) ...<Widget>[
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('auth-session-sign-in'),
                onPressed: onSignInRequested,
                child: const Text('Sign in'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
