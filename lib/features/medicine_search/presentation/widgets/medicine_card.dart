import 'package:flutter/material.dart';

import '../../domain/entities/medicine.dart';
import 'prescription_badge.dart';

/// Responsive summary card for one medicine search result.
class MedicineCard extends StatelessWidget {
  const MedicineCard({super.key, required this.medicine, this.onTap});

  final Medicine medicine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final genericAndBrand = <String>[
      if (medicine.brandName != null) 'Brand: ${medicine.brandName}',
      if (medicine.genericName != null) 'Generic: ${medicine.genericName}',
    ].join('  •  ');
    final strengthAndForm = <String>[
      if (medicine.strength != null) medicine.strength!,
      if (medicine.dosageForm != null) medicine.dosageForm!,
    ].join('  •  ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.medication_outlined,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            medicine.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (medicine.requiresPrescription) ...<Widget>[
                          const SizedBox(width: 8),
                          const PrescriptionBadge(),
                        ],
                      ],
                    ),
                    if (genericAndBrand.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        genericAndBrand,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (strengthAndForm.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(strengthAndForm, style: theme.textTheme.labelMedium),
                    ],
                    if (medicine.description != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        medicine.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (onTap != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'View details',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: colorScheme.primary,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
