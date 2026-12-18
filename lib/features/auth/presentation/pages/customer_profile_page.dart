import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/user_session.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_submit_button.dart';

/// Basic, read-only customer profile derived from [UserSession].
///
/// A guest sees a sign-in call-to-action. There is no profile-edit operation in
/// the existing domain contracts, so no editing UI is invented here.
final class CustomerProfilePage extends StatelessWidget {
  const CustomerProfilePage({this.onSignInRequested, super.key});

  final VoidCallback? onSignInRequested;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      appBarTitle: 'Profile',
      title: 'Your profile',
      subtitle: 'Identity details for the current session.',
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          if (state.isSessionLoading) {
            return const Center(
              key: Key('auth-profile-loading'),
              child: CircularProgressIndicator(),
            );
          }

          final session = state.session;
          if (session is AsyncFailure<UserSession>) {
            return _ErrorState(failure: session.failure);
          }

          if (session is AsyncSuccess<UserSession>) {
            final value = session.data;
            if (!value.isAuthenticated) {
              return _GuestState(onSignInRequested: onSignInRequested);
            }
            return _AuthenticatedState(session: value);
          }

          return const Center(
            key: Key('auth-profile-loading'),
            child: CircularProgressIndicator(),
          );
        },
      ),
    );
  }
}

final class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        key: const Key('auth-profile-error'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.error_outline, size: 48),
          const SizedBox(height: 12),
          Text(
            'We could not load your profile.',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(failure.message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('auth-profile-retry'),
            onPressed: () => unawaited(context.read<AuthCubit>().initialize()),
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

final class _GuestState extends StatelessWidget {
  const _GuestState({this.onSignInRequested});

  final VoidCallback? onSignInRequested;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('auth-profile-guest'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          Icons.person_off_outlined,
          size: 48,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          'Browsing as a guest',
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        const Text(
          'Sign in to see your profile and manage reservations.',
          textAlign: TextAlign.center,
        ),
        if (onSignInRequested != null) ...<Widget>[
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('auth-profile-sign-in'),
            onPressed: onSignInRequested,
            child: const Text('Sign in'),
          ),
        ],
      ],
    );
  }
}

final class _AuthenticatedState extends StatelessWidget {
  const _AuthenticatedState({required this.session});

  final UserSession session;

  Future<void> _confirmSignOut(BuildContext context) async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again for protected actions.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Stay signed in'),
          ),
          FilledButton(
            key: const Key('auth-profile-sign-out-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (shouldSignOut != true || !context.mounted) return;
    unawaited(context.read<AuthCubit>().signOut());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = MaterialLocalizations.of(context);
    final authState = context.watch<AuthCubit>().state;
    final signOutFailure = authState.failureFor(AuthCommand.signOut);
    final isSigningOut = authState.signOut is AsyncLoading<void>;

    return Column(
      key: const Key('auth-profile-authenticated'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            CircleAvatar(child: Text(_avatarInitial(session))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    session.displayName ?? 'Customer',
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    session.email ?? 'No contact email on this session.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Chip(
              label: const Text('Signed in'),
              visualDensity: VisualDensity.compact,
              avatar: Icon(
                Icons.check_circle_outline,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _DetailRow(label: 'Account ID', value: session.userId ?? '—'),
        if (session.authenticatedAt != null)
          _DetailRow(
            label: 'Signed in',
            value: formatter.formatMediumDate(
              session.authenticatedAt!.toLocal(),
            ),
          ),
        if (session.expiresAt != null)
          _DetailRow(
            label: 'Session expires',
            value: formatter.formatMediumDate(session.expiresAt!.toLocal()),
          ),
        if (signOutFailure != null) ...<Widget>[
          const SizedBox(height: 12),
          AuthFailureBanner(
            failure: signOutFailure,
            bannerKey: const Key('auth-profile-sign-out-error'),
            onDismiss: () => context.read<AuthCubit>().resetCommandState(
              AuthCommand.signOut,
            ),
          ),
        ],
        const SizedBox(height: 20),
        AuthSubmitButton(
          label: 'Sign out',
          loadingLabel: 'Signing out…',
          isLoading: isSigningOut,
          buttonKey: const Key('auth-profile-sign-out'),
          onPressed: () => _confirmSignOut(context),
        ),
      ],
    );
  }
}

String _avatarInitial(UserSession session) {
  final candidate = (session.displayName ?? session.email ?? '').trim();
  return candidate.isEmpty ? 'C' : candidate.substring(0, 1).toUpperCase();
}

final class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
