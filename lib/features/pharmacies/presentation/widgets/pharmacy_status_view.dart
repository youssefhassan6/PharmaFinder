import 'package:flutter/material.dart';

import '../../../../core/error/failure.dart';

/// Constrains wide viewports to a comfortable readable width.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    required this.child,
    this.maxWidth = 1080,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Computes responsive grid column counts from available viewport width.
int responsiveColumnCount(double width) {
  if (width >= 960) {
    return 3;
  }
  if (width >= 600) {
    return 2;
  }
  return 1;
}

/// Renders [items] as a 1-column list on compact widths and multi-column rows
/// on wider viewports without fixed-aspect-ratio clipping.
class ResponsiveCardGrid<T> extends StatelessWidget {
  const ResponsiveCardGrid({
    required this.items,
    required this.itemBuilder,
    this.spacing = 12,
    this.shrinkWrap = false,
    this.physics,
    super.key,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final double spacing;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = responsiveColumnCount(constraints.maxWidth);
        if (columns == 1) {
          return ListView.separated(
            shrinkWrap: shrinkWrap,
            physics: physics,
            itemCount: items.length,
            separatorBuilder: (_, _) => SizedBox(height: spacing),
            itemBuilder: (context, index) => itemBuilder(context, items[index]),
          );
        }

        final rowCount = (items.length / columns).ceil();
        return ListView.separated(
          shrinkWrap: shrinkWrap,
          physics: physics,
          itemCount: rowCount,
          separatorBuilder: (_, _) => SizedBox(height: spacing),
          itemBuilder: (context, rowIndex) {
            final start = rowIndex * columns;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List<Widget>.generate(columns, (colIndex) {
                final itemIndex = start + colIndex;
                final child = itemIndex < items.length
                    ? itemBuilder(context, items[itemIndex])
                    : const SizedBox.shrink();
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: colIndex < columns - 1 ? spacing : 0,
                    ),
                    child: child,
                  ),
                );
              }),
            );
          },
        );
      },
    );
  }
}

/// Shared loading indicator view for pharmacy screens.
class PharmacyLoadingView extends StatelessWidget {
  const PharmacyLoadingView({
    this.message = 'Loading pharmacy information...',
    super.key,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared empty-state view for pharmacy screens.
class PharmacyEmptyView extends StatelessWidget {
  const PharmacyEmptyView({
    required this.title,
    required this.message,
    this.icon = Icons.local_pharmacy_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 52, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared error-state view mapping [Failure] categories to clear messaging.
class PharmacyErrorView extends StatelessWidget {
  const PharmacyErrorView({
    required this.failure,
    this.onRetry,
    super.key,
  });

  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presentation = _describeFailure(failure.category);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                presentation.icon,
                size: 52,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                presentation.title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                failure.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

({String title, IconData icon}) _describeFailure(FailureCategory? category) {
  return switch (category) {
    FailureCategory.notFound => (
      title: 'Not found',
      icon: Icons.search_off_outlined,
    ),
    FailureCategory.network => (
      title: 'Connection issue',
      icon: Icons.wifi_off_outlined,
    ),
    FailureCategory.serviceUnavailable => (
      title: 'Service unavailable',
      icon: Icons.cloud_off_outlined,
    ),
    FailureCategory.unauthenticated || FailureCategory.unauthorized => (
      title: 'Access restricted',
      icon: Icons.lock_outline,
    ),
    FailureCategory.validation => (
      title: 'Invalid request',
      icon: Icons.error_outline,
    ),
    FailureCategory.staleAvailability => (
      title: 'Outdated availability',
      icon: Icons.history_toggle_off,
    ),
    FailureCategory.conflict => (
      title: 'Request conflict',
      icon: Icons.warning_amber_outlined,
    ),
    null => (
      title: 'Something went wrong',
      icon: Icons.error_outline,
    ),
  };
}
