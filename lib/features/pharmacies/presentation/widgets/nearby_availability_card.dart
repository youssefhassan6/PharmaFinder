import 'package:flutter/material.dart';

import '../../domain/entities/medicine_availability_lookup.dart';
import '../../domain/entities/nearby_medicine_availability.dart';
import 'availability_status_badge.dart';

/// Card displaying a combined nearby branch and medicine availability result.
class NearbyAvailabilityCard extends StatelessWidget {
  const NearbyAvailabilityCard({
    required this.result,
    this.onTap,
    this.onReservePressed,
    super.key,
  });

  final NearbyMedicineAvailabilityResult result;
  final VoidCallback? onTap;
  final VoidCallback? onReservePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final branch = result.branch;
    final lookup = result.availability;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          branch.displayName,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          branch.addressLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatDistanceMeters(result.distanceMeters),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  AvailabilityStatusBadge(state: lookup.state),
                  if (lookup.record != null)
                    Text(
                      'Observed ${formatLocalDateTime(lookup.record!.observedAt.toLocal())}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (lookup.state == MedicineAvailabilityLookupState.stale) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  'Observation expired; status is not guaranteed.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                ),
              ],
              if (onReservePressed != null &&
                  branch.isActive &&
                  lookup.state ==
                      MedicineAvailabilityLookupState.available) ...<Widget>[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    onPressed: onReservePressed,
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: const Text('Reserve'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Formats a distance in meters as meters (<1000 m) or kilometers.
String formatDistanceMeters(double meters) {
  if (meters < 1000) {
    return '${meters.round()} m';
  }
  return '${(meters / 1000).toStringAsFixed(1)} km';
}
