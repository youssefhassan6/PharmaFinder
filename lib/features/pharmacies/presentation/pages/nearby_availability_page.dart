import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/nearby_medicine_availability.dart';
import '../../domain/repositories/customer_location_service.dart';
import '../../domain/usecases/find_nearby_medicine_availability_use_case.dart';
import '../../domain/usecases/get_customer_location_use_case.dart';
import '../cubit/nearby_availability_cubit.dart';
import '../cubit/nearby_availability_state.dart';
import '../widgets/nearby_availability_card.dart';
import '../widgets/pharmacy_status_view.dart';

/// Page displaying nearby active pharmacy branches and their medicine
/// availability lookup state for a given [medicineId].
class NearbyAvailabilityPage extends StatelessWidget {
  const NearbyAvailabilityPage({
    required this.medicineId,
    this.findNearbyUseCase,
    this.getCustomerLocationUseCase,
    this.cubit,
    this.initialLatitude = 30.0444,
    this.initialLongitude = 31.2357,
    this.initialRadiusMeters = 5000,
    this.pageSize = 10,
    this.resolveDeviceLocationOnInit = false,
    this.onBranchSelected,
    this.onReservePressed,
    super.key,
  }) : assert(
         findNearbyUseCase != null || cubit != null,
         'Provide either findNearbyUseCase or cubit.',
       );

  final String medicineId;
  final FindNearbyMedicineAvailabilityUseCase? findNearbyUseCase;
  final GetCustomerLocationUseCase? getCustomerLocationUseCase;
  final NearbyAvailabilityCubit? cubit;
  final double initialLatitude;
  final double initialLongitude;
  final double initialRadiusMeters;
  final int pageSize;
  final bool resolveDeviceLocationOnInit;
  final void Function(String pharmacyId, String branchId)? onBranchSelected;
  final void Function(String medicineId, String pharmacyBranchId)?
  onReservePressed;

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<NearbyAvailabilityCubit>.value(
        value: cubit!,
        child: NearbyAvailabilityView(
          onBranchSelected: onBranchSelected,
          onReservePressed: onReservePressed,
        ),
      );
    }

    return BlocProvider<NearbyAvailabilityCubit>(
      key: ValueKey<String>(
        '$medicineId::$initialLatitude::$initialLongitude::$initialRadiusMeters::$resolveDeviceLocationOnInit',
      ),
      create: (_) {
        final created = NearbyAvailabilityCubit(
          findNearbyAvailability: findNearbyUseCase!,
          getCustomerLocation: getCustomerLocationUseCase,
          initialLatitude: initialLatitude,
          initialLongitude: initialLongitude,
          initialRadiusMeters: initialRadiusMeters,
          pageSize: pageSize,
        );
        if (resolveDeviceLocationOnInit && getCustomerLocationUseCase != null) {
          created.resolveDeviceLocationAndSearch(medicineId: medicineId);
        } else {
          created.search(medicineId: medicineId);
        }
        return created;
      },
      child: NearbyAvailabilityView(
        onBranchSelected: onBranchSelected,
        onReservePressed: onReservePressed,
      ),
    );
  }
}

/// Content view for [NearbyAvailabilityPage].
class NearbyAvailabilityView extends StatelessWidget {
  const NearbyAvailabilityView({
    this.onBranchSelected,
    this.onReservePressed,
    super.key,
  });

  final void Function(String pharmacyId, String branchId)? onBranchSelected;
  final void Function(String medicineId, String pharmacyBranchId)?
  onReservePressed;

  static const List<double> _radiusOptions = <double>[2000, 5000, 10000, 25000];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby Pharmacies')),
      body: BlocBuilder<NearbyAvailabilityCubit, NearbyAvailabilityState>(
        builder: (context, state) {
          final cubit = context.read<NearbyAvailabilityCubit>();
          return ResponsiveContentContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _NearbySearchControls(
                  state: state,
                  radiusOptions: _radiusOptions,
                  supportsDeviceLocation: cubit.supportsDeviceLocation,
                  onUseDeviceLocation: () =>
                      cubit.resolveDeviceLocationAndSearch(),
                  onEditLocation: () => _showLocationDialog(context, state),
                  onRadiusSelected: cubit.updateRadius,
                ),
                _LocationBanner(
                  showWhenStatusInitial:
                      state.status
                          is! AsyncInitial<
                            List<NearbyMedicineAvailabilityResult>
                          >,
                  locationStatus: state.locationStatus,
                  onRetryLocation: () =>
                      cubit.resolveDeviceLocationAndSearch(),
                  onEnterManually: () => _showLocationDialog(context, state),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildResults(context, state)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildResults(BuildContext context, NearbyAvailabilityState state) {
    final locStatus = state.locationStatus;
    if (state.isResolvingLocation &&
        state.status is AsyncInitial<List<NearbyMedicineAvailabilityResult>>) {
      return const PharmacyLoadingView(
        message: 'Checking location access and coordinates...',
      );
    }

    if (state.status is AsyncInitial<List<NearbyMedicineAvailabilityResult>> &&
        locStatus is AsyncSuccess<CustomerLocationOutcome>) {
      final outcome = locStatus.data;
      if (outcome is CustomerLocationPermissionBlocked) {
        return PharmacyEmptyView(
          icon: Icons.location_off_outlined,
          title: _permissionTitle(outcome.status),
          message:
              outcome.message ??
              'Allow location access or enter coordinates manually to search nearby pharmacies.',
          actionLabel: 'Enter coordinates manually',
          onAction: () => _showLocationDialog(context, state),
        );
      }
    }

    if (state.status is AsyncInitial<List<NearbyMedicineAvailabilityResult>> &&
        locStatus is AsyncFailure<CustomerLocationOutcome>) {
      return PharmacyErrorView(
        failure: locStatus.failure,
        onRetry: () =>
            context
                .read<NearbyAvailabilityCubit>()
                .resolveDeviceLocationAndSearch(),
      );
    }

    return switch (state.status) {
      AsyncInitial<List<NearbyMedicineAvailabilityResult>>() ||
      AsyncLoading<List<NearbyMedicineAvailabilityResult>>() =>
        const PharmacyLoadingView(message: 'Finding nearby branches...'),
      AsyncFailure<List<NearbyMedicineAvailabilityResult>>(:final failure) =>
        PharmacyErrorView(
          failure: failure,
          onRetry: () => context.read<NearbyAvailabilityCubit>().retry(),
        ),
      AsyncSuccess<List<NearbyMedicineAvailabilityResult>>(:final data)
          when data.isEmpty =>
        PharmacyEmptyView(
          icon: Icons.location_searching_outlined,
          title: 'No branches within ${formatDistanceMeters(state.radiusMeters)}',
          message:
              'Try expanding your search radius or choosing another location.',
          actionLabel: state.radiusMeters < _radiusOptions.last
              ? 'Expand to ${formatDistanceMeters(_radiusOptions.last)}'
              : null,
          onAction: state.radiusMeters < _radiusOptions.last
              ? () => context
                  .read<NearbyAvailabilityCubit>()
                  .updateRadius(_radiusOptions.last)
              : null,
        ),
      AsyncSuccess<List<NearbyMedicineAvailabilityResult>>(:final data) =>
        RefreshIndicator(
          onRefresh: () => context.read<NearbyAvailabilityCubit>().retry(),
          child: ListView.separated(
            itemCount:
                data.length +
                (state.canLoadMore ||
                        state.isLoadingMore ||
                        state.loadMoreFailure != null
                    ? 1
                    : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index < data.length) {
                final item = data[index];
                return NearbyAvailabilityCard(
                  result: item,
                  onTap: onBranchSelected == null
                      ? null
                      : () => onBranchSelected!(
                          item.branch.pharmacyId,
                          item.branch.id,
                        ),
                  onReservePressed: onReservePressed == null
                      ? null
                      : () => onReservePressed!(
                          item.availability.medicineId,
                          item.branch.id,
                        ),
                );
              }
              return _PaginationFooter(state: state);
            },
          ),
        ),
    };
  }

  Future<void> _showLocationDialog(
    BuildContext context,
    NearbyAvailabilityState state,
  ) async {
    final cubit = context.read<NearbyAvailabilityCubit>();
    final latController = TextEditingController(
      text: state.latitude.toStringAsFixed(4),
    );
    final lngController = TextEditingController(
      text: state.longitude.toStringAsFixed(4),
    );
    String? validationError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Customer Location'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: latController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Latitude (-90 to 90)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lngController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Longitude (-180 to 180)',
                    ),
                  ),
                  if (validationError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      validationError!,
                      style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final lat = double.tryParse(latController.text.trim());
                    final lng = double.tryParse(lngController.text.trim());
                    if (lat == null ||
                        !lat.isFinite ||
                        lat < -90 ||
                        lat > 90) {
                      setDialogState(() {
                        validationError =
                            'Latitude must be a number between -90 and 90.';
                      });
                      return;
                    }
                    if (lng == null ||
                        !lng.isFinite ||
                        lng < -180 ||
                        lng > 180) {
                      setDialogState(() {
                        validationError =
                            'Longitude must be a number between -180 and 180.';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    cubit.updateLocation(latitude: lat, longitude: lng);
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
    latController.dispose();
    lngController.dispose();
  }
}

class _NearbySearchControls extends StatelessWidget {
  const _NearbySearchControls({
    required this.state,
    required this.radiusOptions,
    required this.supportsDeviceLocation,
    required this.onUseDeviceLocation,
    required this.onEditLocation,
    required this.onRadiusSelected,
  });

  final NearbyAvailabilityState state;
  final List<double> radiusOptions;
  final bool supportsDeviceLocation;
  final VoidCallback onUseDeviceLocation;
  final VoidCallback onEditLocation;
  final ValueChanged<double> onRadiusSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.my_location_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Near ${state.latitude.toStringAsFixed(4)}, ${state.longitude.toStringAsFixed(4)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                if (supportsDeviceLocation)
                  IconButton(
                    tooltip: 'Use current location',
                    onPressed: state.isResolvingLocation
                        ? null
                        : onUseDeviceLocation,
                    icon: state.isResolvingLocation
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.gps_fixed),
                  ),
                TextButton(
                  onPressed: onEditLocation,
                  child: const Text('Change'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: radiusOptions.map((radius) {
                return ChoiceChip(
                  label: Text(formatDistanceMeters(radius)),
                  selected: state.radiusMeters == radius,
                  onSelected: (_) => onRadiusSelected(radius),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({
    required this.showWhenStatusInitial,
    required this.locationStatus,
    required this.onRetryLocation,
    required this.onEnterManually,
  });

  final bool showWhenStatusInitial;
  final AsyncState<CustomerLocationOutcome> locationStatus;
  final VoidCallback onRetryLocation;
  final VoidCallback onEnterManually;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!showWhenStatusInitial &&
        locationStatus is! AsyncLoading<CustomerLocationOutcome>) {
      return const SizedBox.shrink();
    }
    return switch (locationStatus) {
      AsyncLoading<CustomerLocationOutcome>() => const Padding(
        padding: EdgeInsets.only(top: 12),
        child: LinearProgressIndicator(),
      ),
      AsyncFailure<CustomerLocationOutcome>(:final failure) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Card(
          color: theme.colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Unable to determine device location',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  failure.message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    TextButton(
                      onPressed: onRetryLocation,
                      child: const Text('Retry location'),
                    ),
                    TextButton(
                      onPressed: onEnterManually,
                      child: const Text('Enter coordinates'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      AsyncSuccess<CustomerLocationOutcome>(
        data: CustomerLocationPermissionBlocked(:final status, :final message),
      ) =>
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            color: theme.colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _permissionTitle(status),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                  if (message != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <Widget>[
                      if (status != LocationPermissionStatus.permanentlyDenied)
                        TextButton(
                          onPressed: onRetryLocation,
                          child: const Text('Retry location'),
                        ),
                      TextButton(
                        onPressed: onEnterManually,
                        child: const Text('Enter coordinates'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      AsyncInitial<CustomerLocationOutcome>() ||
      AsyncSuccess<CustomerLocationOutcome>() =>
        const SizedBox.shrink(),
    };
  }
}

String _permissionTitle(LocationPermissionStatus status) {
  return switch (status) {
    LocationPermissionStatus.granted => 'Location access granted',
    LocationPermissionStatus.denied => 'Location permission needed',
    LocationPermissionStatus.permanentlyDenied =>
      'Location permission permanently denied',
    LocationPermissionStatus.serviceDisabled => 'Location services disabled',
  };
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({required this.state});

  final NearbyAvailabilityState state;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.loadMoreFailure != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: <Widget>[
            Text(
              state.loadMoreFailure!.message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () =>
                  context.read<NearbyAvailabilityCubit>().loadMore(),
              child: const Text('Retry loading more'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: OutlinedButton(
          onPressed: () => context.read<NearbyAvailabilityCubit>().loadMore(),
          child: const Text('Load more branches'),
        ),
      ),
    );
  }
}
