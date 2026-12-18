import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/nearby_medicine_availability.dart';
import '../../domain/repositories/customer_location_service.dart';
import '../../domain/usecases/find_nearby_medicine_availability_use_case.dart';
import '../../domain/usecases/get_customer_location_use_case.dart';
import 'nearby_availability_state.dart';

/// Manages customer location resolution, nearby branch availability search,
/// and cursor pagination.
final class NearbyAvailabilityCubit extends Cubit<NearbyAvailabilityState> {
  NearbyAvailabilityCubit({
    required FindNearbyMedicineAvailabilityUseCase findNearbyAvailability,
    GetCustomerLocationUseCase? getCustomerLocation,
    double initialLatitude = 30.0444,
    double initialLongitude = 31.2357,
    double initialRadiusMeters = 5000,
    int pageSize = 10,
  }) : _findNearbyAvailability = findNearbyAvailability,
       _getCustomerLocation = getCustomerLocation,
       super(
         NearbyAvailabilityState(
           latitude: initialLatitude,
           longitude: initialLongitude,
           radiusMeters: initialRadiusMeters,
           pageSize: pageSize,
         ),
       );

  final FindNearbyMedicineAvailabilityUseCase _findNearbyAvailability;
  final GetCustomerLocationUseCase? _getCustomerLocation;

  bool get supportsDeviceLocation => _getCustomerLocation != null;

  /// Requests customer location from [GetCustomerLocationUseCase] and, if
  /// granted, searches nearby branches for [medicineId] (or current state ID).
  Future<void> resolveDeviceLocationAndSearch({
    String? medicineId,
    bool requestPermission = true,
  }) async {
    final nextMedicineId = medicineId ?? state.medicineId;
    final locationUseCase = _getCustomerLocation;
    if (locationUseCase == null) {
      await search(medicineId: nextMedicineId);
      return;
    }

    emit(
      state.copyWith(
        medicineId: nextMedicineId,
        locationStatus: const AsyncLoading<CustomerLocationOutcome>(),
      ),
    );

    final locationResult = await locationUseCase(
      requestPermission: requestPermission,
    );
    if (isClosed) {
      return;
    }

    await locationResult.fold(
      onSuccess: (outcome) async {
        switch (outcome) {
          case CustomerLocationGranted(:final location):
            emit(
              state.copyWith(
                latitude: location.latitude,
                longitude: location.longitude,
                locationStatus: AsyncSuccess<CustomerLocationOutcome>(outcome),
              ),
            );
            await search(
              medicineId: nextMedicineId,
              latitude: location.latitude,
              longitude: location.longitude,
            );
          case CustomerLocationPermissionBlocked():
            emit(
              state.copyWith(
                locationStatus: AsyncSuccess<CustomerLocationOutcome>(outcome),
              ),
            );
        }
      },
      onFailure: (Failure failure) async {
        emit(
          state.copyWith(
            locationStatus: AsyncFailure<CustomerLocationOutcome>(failure),
          ),
        );
      },
    );
  }

  Future<void> search({
    String? medicineId,
    double? latitude,
    double? longitude,
    double? radiusMeters,
  }) async {
    final nextMedicineId = medicineId ?? state.medicineId;
    final nextLat = latitude ?? state.latitude;
    final nextLng = longitude ?? state.longitude;
    final nextRadius = radiusMeters ?? state.radiusMeters;

    emit(
      state.copyWith(
        medicineId: nextMedicineId,
        latitude: nextLat,
        longitude: nextLng,
        radiusMeters: nextRadius,
        status: const AsyncLoading<List<NearbyMedicineAvailabilityResult>>(),
        clearNextCursor: true,
        isLoadingMore: false,
        clearLoadMoreFailure: true,
      ),
    );

    final result = await _findNearbyAvailability(
      medicineId: nextMedicineId,
      latitude: nextLat,
      longitude: nextLng,
      radiusMeters: nextRadius,
      pageSize: state.pageSize,
    );

    if (isClosed) {
      return;
    }

    result.fold(
      onSuccess: (page) => emit(
        state.copyWith(
          status: AsyncSuccess<List<NearbyMedicineAvailabilityResult>>(
            page.items,
          ),
          nextCursor: page.nextCursor,
          clearNextCursor: page.nextCursor == null,
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          status: AsyncFailure<List<NearbyMedicineAvailabilityResult>>(failure),
          clearNextCursor: true,
        ),
      ),
    );
  }

  /// Applies manually entered coordinates and clears any previous location
  /// permission/error banner since the user chose an explicit fallback.
  Future<void> updateLocation({
    required double latitude,
    required double longitude,
  }) {
    emit(
      state.copyWith(
        locationStatus: const AsyncInitial<CustomerLocationOutcome>(),
      ),
    );
    return search(latitude: latitude, longitude: longitude);
  }

  Future<void> updateRadius(double radiusMeters) {
    return search(radiusMeters: radiusMeters);
  }

  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    final currentStatus = state.status;
    if (cursor == null ||
        state.isLoadingMore ||
        currentStatus is! AsyncSuccess<List<NearbyMedicineAvailabilityResult>>) {
      return;
    }

    emit(state.copyWith(isLoadingMore: true, clearLoadMoreFailure: true));

    final result = await _findNearbyAvailability(
      medicineId: state.medicineId,
      latitude: state.latitude,
      longitude: state.longitude,
      radiusMeters: state.radiusMeters,
      pageCursor: cursor,
      pageSize: state.pageSize,
    );

    if (isClosed) {
      return;
    }

    result.fold(
      onSuccess: (page) {
        final combined = List<NearbyMedicineAvailabilityResult>.unmodifiable(
          <NearbyMedicineAvailabilityResult>[
            ...currentStatus.data,
            ...page.items,
          ],
        );
        emit(
          state.copyWith(
            status: AsyncSuccess<List<NearbyMedicineAvailabilityResult>>(
              combined,
            ),
            nextCursor: page.nextCursor,
            clearNextCursor: page.nextCursor == null,
            isLoadingMore: false,
            clearLoadMoreFailure: true,
          ),
        );
      },
      onFailure: (failure) => emit(
        state.copyWith(
          isLoadingMore: false,
          loadMoreFailure: failure,
        ),
      ),
    );
  }

  Future<void> retry() => search();
}
