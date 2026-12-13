import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine_availability_lookup.dart';
import '../../domain/usecases/get_branch_detail_use_case.dart';
import '../../domain/usecases/get_medicine_availability_use_case.dart';
import '../cubit/branch_detail_cubit.dart';
import '../cubit/branch_detail_state.dart';
import '../widgets/availability_status_badge.dart';
import '../widgets/opening_hours_card.dart';
import '../widgets/pharmacy_status_view.dart';

/// Detail page for a [PharmacyBranch], including opening hours and optional
/// medicine availability lookup.
class BranchDetailPage extends StatelessWidget {
  const BranchDetailPage({
    required this.pharmacyBranchId,
    this.pharmacyId,
    this.medicineId,
    this.getBranchDetailUseCase,
    this.getMedicineAvailabilityUseCase,
    this.cubit,
    this.onOpenPharmacy,
    this.onReservePressed,
    super.key,
  }) : assert(
         (getBranchDetailUseCase != null &&
                 getMedicineAvailabilityUseCase != null) ||
             cubit != null,
         'Provide either both use cases or a cubit.',
       );

  final String pharmacyBranchId;
  final String? pharmacyId;
  final String? medicineId;
  final GetBranchDetailUseCase? getBranchDetailUseCase;
  final GetMedicineAvailabilityUseCase? getMedicineAvailabilityUseCase;
  final BranchDetailCubit? cubit;
  final void Function(String pharmacyId)? onOpenPharmacy;
  final void Function(String medicineId, String pharmacyBranchId)?
  onReservePressed;

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<BranchDetailCubit>.value(
        value: cubit!,
        child: BranchDetailView(
          onOpenPharmacy: onOpenPharmacy,
          onReservePressed: onReservePressed,
        ),
      );
    }

    return BlocProvider<BranchDetailCubit>(
      key: ValueKey<String>(
        '${pharmacyId ?? ''}::$pharmacyBranchId::${medicineId ?? ''}',
      ),
      create: (_) => BranchDetailCubit(
        getBranchDetail: getBranchDetailUseCase!,
        getMedicineAvailability: getMedicineAvailabilityUseCase!,
      )..load(
          pharmacyBranchId: pharmacyBranchId,
          expectedPharmacyId: pharmacyId,
          medicineId: medicineId,
        ),
      child: BranchDetailView(
        onOpenPharmacy: onOpenPharmacy,
        onReservePressed: onReservePressed,
      ),
    );
  }
}

/// Content view for [BranchDetailPage].
class BranchDetailView extends StatelessWidget {
  const BranchDetailView({
    this.onOpenPharmacy,
    this.onReservePressed,
    super.key,
  });

  final void Function(String pharmacyId)? onOpenPharmacy;
  final void Function(String medicineId, String pharmacyBranchId)?
  onReservePressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Branch Details')),
      body: BlocBuilder<BranchDetailCubit, BranchDetailState>(
        builder: (context, state) {
          return switch (state.status) {
            AsyncInitial<BranchDetail>() ||
            AsyncLoading<BranchDetail>() =>
              const PharmacyLoadingView(message: 'Loading branch details...'),
            AsyncFailure<BranchDetail>(:final failure) => PharmacyErrorView(
              failure: failure,
              onRetry: () => context.read<BranchDetailCubit>().refresh(),
            ),
            AsyncSuccess<BranchDetail>(:final data) => _BranchDetailContent(
              detail: data,
              medicineId: state.medicineId,
              availabilityStatus: state.availabilityLookupStatus,
              onOpenPharmacy: onOpenPharmacy,
              onReservePressed: onReservePressed,
            ),
          };
        },
      ),
    );
  }
}

class _BranchDetailContent extends StatelessWidget {
  const _BranchDetailContent({
    required this.detail,
    required this.medicineId,
    required this.availabilityStatus,
    this.onOpenPharmacy,
    this.onReservePressed,
  });

  final BranchDetail detail;
  final String? medicineId;
  final AsyncState<MedicineAvailabilityLookup>? availabilityStatus;
  final void Function(String pharmacyId)? onOpenPharmacy;
  final void Function(String medicineId, String pharmacyBranchId)?
  onReservePressed;

  @override
  Widget build(BuildContext context) {
    final infoAndAvailability = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _BranchInfoCard(detail: detail, onOpenPharmacy: onOpenPharmacy),
        if (availabilityStatus != null) ...<Widget>[
          const SizedBox(height: 16),
          _buildAvailabilitySection(context, availabilityStatus!),
        ],
      ],
    );

    final scheduleCard = OpeningHoursCard(
      openingHours: detail.branch.openingHours,
    );

    return SingleChildScrollView(
      child: ResponsiveContentContainer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 840) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: infoAndAvailability),
                  const SizedBox(width: 16),
                  Expanded(child: scheduleCard),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                infoAndAvailability,
                const SizedBox(height: 16),
                scheduleCard,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAvailabilitySection(
    BuildContext context,
    AsyncState<MedicineAvailabilityLookup> lookupState,
  ) {
    return switch (lookupState) {
      AsyncInitial<MedicineAvailabilityLookup>() ||
      AsyncLoading<MedicineAvailabilityLookup>() => const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: PharmacyLoadingView(message: 'Checking availability...'),
        ),
      ),
      AsyncFailure<MedicineAvailabilityLookup>(:final failure) => Card(
        child: PharmacyErrorView(
          failure: failure,
          onRetry: medicineId == null
              ? null
              : () => context
                  .read<BranchDetailCubit>()
                  .checkMedicineAvailability(medicineId!),
        ),
      ),
      AsyncSuccess<MedicineAvailabilityLookup>(:final data) =>
        AvailabilityDetailsCard(
          lookup: data,
          isBranchActive: detail.branch.isActive,
          onReservePressed: onReservePressed == null
              ? null
              : () => onReservePressed!(data.medicineId, detail.branch.id),
        ),
    };
  }
}

class _BranchInfoCard extends StatelessWidget {
  const _BranchInfoCard({required this.detail, this.onOpenPharmacy});

  final BranchDetail detail;
  final void Function(String pharmacyId)? onOpenPharmacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final branch = detail.branch;
    final pharmacy = detail.pharmacy;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    branch.displayName,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(branch.isActive ? 'Active branch' : 'Inactive'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (onOpenPharmacy != null)
              TextButton.icon(
                onPressed: () => onOpenPharmacy!(pharmacy.id),
                icon: const Icon(Icons.local_pharmacy_outlined, size: 18),
                label: Text(pharmacy.displayName),
              )
            else
              Text(
                pharmacy.displayName,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Address',
              value: branch.addressLabel,
            ),
            const SizedBox(height: 12),
            _InfoRow(
              icon: Icons.my_location_outlined,
              label: 'Coordinates (WGS84)',
              value:
                  '${branch.location.latitude.toStringAsFixed(4)}, ${branch.location.longitude.toStringAsFixed(4)}',
            ),
            if (branch.phoneNumber != null) ...<Widget>[
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Phone',
                value: branch.phoneNumber!,
              ),
            ],
            if (!branch.isActive) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                'This branch is currently inactive and unavailable for product operations.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
