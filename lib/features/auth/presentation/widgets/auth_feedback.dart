import 'package:flutter/material.dart';

import '../../../../core/error/failure.dart';

/// Inline, user-presentable failure message for an auth form or action.
final class AuthFailureBanner extends StatelessWidget {
  const AuthFailureBanner({
    required this.failure,
    this.onDismiss,
    this.bannerKey = const Key('auth-error-banner'),
    super.key,
  });

  final Failure failure;
  final VoidCallback? onDismiss;
  final Key bannerKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: bannerKey,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.error_outline,
              size: 20,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                failure.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                key: const Key('auth-error-dismiss'),
                tooltip: 'Dismiss',
                icon: const Icon(Icons.close, size: 18),
                color: theme.colorScheme.onErrorContainer,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onDismiss,
              ),
          ],
        ),
      ),
    );
  }
}

/// Inline success message for a completed auth action.
final class AuthSuccessBanner extends StatelessWidget {
  const AuthSuccessBanner({
    required this.message,
    this.bannerKey = const Key('auth-success-banner'),
    super.key,
  });

  final String message;
  final Key bannerKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: bannerKey,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.check_circle_outline,
              size: 20,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
