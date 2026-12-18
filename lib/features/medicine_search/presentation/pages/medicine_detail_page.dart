import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/medicine.dart';
import '../cubit/medicine_detail_cubit.dart';
import '../cubit/medicine_detail_state.dart';
import '../widgets/prescription_badge.dart';

/// Read-only medicine detail screen.
///
/// The screen expects a [MedicineDetailCubit] to be provided above it and
/// loads the medicine identified by [medicineId]. It intentionally exposes no
/// pharmacy availability, reservation action, or medical recommendation.
class MedicineDetailPage extends StatefulWidget {
  const MedicineDetailPage({
    super.key,
    required this.medicineId,
    this.onBackToSearch,
  });

  /// Opaque medicine ID from the route path.
  final String medicineId;

  /// Optional integration hook supplied by the route owner.
  final VoidCallback? onBackToSearch;

  @override
  State<MedicineDetailPage> createState() => _MedicineDetailPageState();
}

class _MedicineDetailPageState extends State<MedicineDetailPage> {
  @override
  void initState() {
    super.initState();
    // `read` does not register a dependency, so it is safe in initState.
    unawaited(context.read<MedicineDetailCubit>().load(widget.medicineId));
  }

  @override
  void didUpdateWidget(covariant MedicineDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.medicineId != widget.medicineId) {
      unawaited(context.read<MedicineDetailCubit>().load(widget.medicineId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final onBack =
        widget.onBackToSearch ??
        (canPop ? () => Navigator.of(context).maybePop() : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine details'),
        leading: onBack == null
            ? null
            : IconButton(
                key: const Key('medicine-detail-appbar-back'),
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
              ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 640;
            final horizontalPadding = isCompact ? 16.0 : 24.0;
            final maxContentWidth = constraints.maxWidth >= 1100
                ? 980.0
                : 760.0;

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isCompact ? 12 : 20,
                    horizontalPadding,
                    0,
                  ),
                  child: BlocBuilder<MedicineDetailCubit, MedicineDetailState>(
                    builder: (context, state) {
                      final failure = state.failure;
                      if (failure != null) {
                        return _DetailErrorState(
                          failure: failure,
                          onRetry: () => unawaited(
                            context.read<MedicineDetailCubit>().retry(),
                          ),
                          onBack: onBack,
                        );
                      }

                      final medicine = state.medicine;
                      if (medicine != null) {
                        return _MedicineDetails(
                          medicine: medicine,
                          isCompact: isCompact,
                        );
                      }

                      return const _DetailLoadingState();
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MedicineDetails extends StatelessWidget {
  const _MedicineDetails({required this.medicine, required this.isCompact});

  final Medicine medicine;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final genericAndBrand = <String>[
      if (medicine.brandName != null) 'Brand: ${medicine.brandName}',
      if (medicine.genericName != null) 'Generic: ${medicine.genericName}',
    ].join('  •  ');

    return SingleChildScrollView(
      key: const Key('medicine-detail-content'),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            child: Padding(
              padding: EdgeInsets.all(isCompact ? 16 : 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: isCompact ? 56 : 72,
                    height: isCompact ? 56 : 72,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(isCompact ? 16 : 20),
                    ),
                    child: Icon(
                      Icons.medication_outlined,
                      size: isCompact ? 28 : 36,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          medicine.displayName,
                          key: const Key('medicine-detail-title'),
                          style:
                              (isCompact
                                      ? theme.textTheme.titleLarge
                                      : theme.textTheme.headlineSmall)
                                  ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (genericAndBrand.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            genericAndBrand,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (medicine.requiresPrescription) ...<Widget>[
                          const SizedBox(height: 10),
                          const PrescriptionBadge(
                            key: Key('medicine-detail-prescription-badge'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (medicine.strength != null || medicine.dosageForm != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (medicine.strength != null)
                  _DetailChip(
                    icon: Icons.straighten,
                    label: medicine.strength!,
                  ),
                if (medicine.dosageForm != null)
                  _DetailChip(
                    icon: Icons.medication_liquid_outlined,
                    label: medicine.dosageForm!,
                  ),
              ],
            ),
          ],
          if (medicine.description != null) ...<Widget>[
            const SizedBox(height: 16),
            _SectionCard(
              key: const Key('medicine-detail-description'),
              title: 'Catalog description',
              child: Text(
                medicine.description!,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ),
          ],
          if (medicine.requiresPrescription) ...<Widget>[
            const SizedBox(height: 16),
            _NoticeCard(
              key: const Key('medicine-detail-prescription-notice'),
              icon: Icons.assignment_outlined,
              title: 'Prescription classification',
              message:
                  'This catalog record is classified as requiring a '
                  'prescription.',
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Catalog information only. This screen does not provide medical '
            'advice, diagnoses, or treatment recommendations.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.onTertiaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLoadingState extends StatelessWidget {
  const _DetailLoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('medicine-detail-loading'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Loading medicine…',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _DetailErrorState extends StatelessWidget {
  const _DetailErrorState({
    required this.failure,
    required this.onRetry,
    required this.onBack,
  });

  final Failure failure;
  final VoidCallback onRetry;
  final VoidCallback? onBack;

  bool get _canRetry {
    return failure.category == null ||
        failure.category == FailureCategory.network ||
        failure.category == FailureCategory.serviceUnavailable;
  }

  String get _title {
    return switch (failure.category) {
      FailureCategory.notFound => 'Medicine not found',
      FailureCategory.validation => 'Invalid medicine reference',
      _ => 'Could not load medicine',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      key: const Key('medicine-detail-error'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              _title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                failure.message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: <Widget>[
                if (_canRetry)
                  FilledButton.tonalIcon(
                    key: const Key('medicine-detail-retry'),
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                if (onBack != null)
                  TextButton.icon(
                    key: const Key('medicine-detail-back'),
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to search'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
