import 'package:flutter/material.dart';

import '../../domain/entities/medicine_availability.dart';
import '../../domain/entities/medicine_availability_lookup.dart';

/// Displays the distinct domain state of a [MedicineAvailabilityLookup].
///
/// Preserves the contract distinctions among available, unavailable, unknown,
/// stale, and missing observations without presenting stale data as confirmed.
class AvailabilityStatusBadge extends StatelessWidget {
  const AvailabilityStatusBadge({required this.state, super.key});

  final MedicineAvailabilityLookupState state;

  @override
  Widget build(BuildContext context) {
    final style = _badgeStyle(Theme.of(context).colorScheme, state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: style.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(style.icon, size: 16, color: style.foreground),
          const SizedBox(width: 6),
          Text(
            style.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: style.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Detailed availability card showing advisory disclaimers and local timestamps.
class AvailabilityDetailsCard extends StatelessWidget {
  const AvailabilityDetailsCard({
    required this.lookup,
    required this.isBranchActive,
    this.onReservePressed,
    super.key,
  });

  final MedicineAvailabilityLookup lookup;
  final bool isBranchActive;
  final VoidCallback? onReservePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final record = lookup.record;
    final guidance = _guidanceText(lookup);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  'Medicine Availability',
                  style: theme.textTheme.titleMedium,
                ),
                AvailabilityStatusBadge(state: lookup.state),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              guidance,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (record != null) ...<Widget>[
              const SizedBox(height: 12),
              _TimestampRow(
                label: 'Observed',
                utcDateTime: record.observedAt,
              ),
              if (record.validUntil != null) ...<Widget>[
                const SizedBox(height: 4),
                _TimestampRow(
                  label: lookup.state == MedicineAvailabilityLookupState.stale
                      ? 'Expired at'
                      : 'Valid until',
                  utcDateTime: record.validUntil!,
                ),
              ],
              if (lookup.state == MedicineAvailabilityLookupState.stale) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Recorded status before expiry: ${_statusLabel(record.status)} (unconfirmed)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
            if (onReservePressed != null &&
                isBranchActive &&
                lookup.state ==
                    MedicineAvailabilityLookupState.available) ...<Widget>[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onReservePressed,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Reserve at this branch'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimestampRow extends StatelessWidget {
  const _TimestampRow({required this.label, required this.utcDateTime});

  final String label;
  final DateTime utcDateTime;

  @override
  Widget build(BuildContext context) {
    final local = utcDateTime.toLocal();
    return Text(
      '$label: ${formatLocalDateTime(local)}',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Formats a local [DateTime] for display without mutating domain UTC values.
String formatLocalDateTime(DateTime local) {
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}

String _guidanceText(MedicineAvailabilityLookup lookup) {
  return switch (lookup.state) {
    MedicineAvailabilityLookupState.available =>
      'Reported available. Availability is advisory only and will be re-checked when a reservation is created.',
    MedicineAvailabilityLookupState.unavailable =>
      'Currently reported unavailable at this branch.',
    MedicineAvailabilityLookupState.unknown =>
      'An observation exists, but availability could not be confirmed.',
    MedicineAvailabilityLookupState.stale =>
      'This availability observation is outdated and cannot be treated as a current availability guarantee.',
    MedicineAvailabilityLookupState.missing =>
      'No availability record has been reported for this medicine at this branch.',
  };
}

String _statusLabel(MedicineAvailabilityStatus status) {
  return switch (status) {
    MedicineAvailabilityStatus.available => 'Available',
    MedicineAvailabilityStatus.unavailable => 'Unavailable',
    MedicineAvailabilityStatus.unknown => 'Unknown',
  };
}

({Color background, Color foreground, Color border, IconData icon, String label})
_badgeStyle(ColorScheme scheme, MedicineAvailabilityLookupState state) {
  return switch (state) {
    MedicineAvailabilityLookupState.available => (
      background: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
      border: scheme.primary.withValues(alpha: 0.35),
      icon: Icons.check_circle_outline,
      label: 'Available (advisory)',
    ),
    MedicineAvailabilityLookupState.unavailable => (
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
      border: scheme.error.withValues(alpha: 0.35),
      icon: Icons.cancel_outlined,
      label: 'Unavailable',
    ),
    MedicineAvailabilityLookupState.unknown => (
      background: scheme.surfaceContainerHighest,
      foreground: scheme.onSurfaceVariant,
      border: scheme.outlineVariant,
      icon: Icons.help_outline,
      label: 'Unknown',
    ),
    MedicineAvailabilityLookupState.stale => (
      background: scheme.tertiaryContainer,
      foreground: scheme.onTertiaryContainer,
      border: scheme.tertiary.withValues(alpha: 0.4),
      icon: Icons.history_toggle_off,
      label: 'Outdated (stale)',
    ),
    MedicineAvailabilityLookupState.missing => (
      background: scheme.surfaceContainerLow,
      foreground: scheme.onSurfaceVariant,
      border: scheme.outlineVariant,
      icon: Icons.remove_circle_outline,
      label: 'Not reported',
    ),
  };
}
