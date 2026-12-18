import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/nearby_medicine_availability.dart';
import '../../domain/repositories/customer_location_service.dart';

/// Immutable UI state for searching nearby branches with medicine availability.
final class NearbyAvailabilityState {
  const NearbyAvailabilityState({
    this.medicineId = '',
    this.latitude = 30.0444,
    this.longitude = 31.2357,
    this.radiusMeters = 5000,
    this.pageSize = 10,
    this.locationStatus = const AsyncInitial<CustomerLocationOutcome>(),
    this.status = const AsyncInitial<List<NearbyMedicineAvailabilityResult>>(),
    this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreFailure,
  });

  final String medicineId;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final int pageSize;
  final AsyncState<CustomerLocationOutcome> locationStatus;
  final AsyncState<List<NearbyMedicineAvailabilityResult>> status;
  final String? nextCursor;
  final bool isLoadingMore;
  final Failure? loadMoreFailure;

  bool get canLoadMore => nextCursor != null && !isLoadingMore;

  bool get isResolvingLocation =>
      locationStatus is AsyncLoading<CustomerLocationOutcome>;

  NearbyAvailabilityState copyWith({
    String? medicineId,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    int? pageSize,
    AsyncState<CustomerLocationOutcome>? locationStatus,
    AsyncState<List<NearbyMedicineAvailabilityResult>>? status,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? isLoadingMore,
    Failure? loadMoreFailure,
    bool clearLoadMoreFailure = false,
  }) {
    return NearbyAvailabilityState(
      medicineId: medicineId ?? this.medicineId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      pageSize: pageSize ?? this.pageSize,
      locationStatus: locationStatus ?? this.locationStatus,
      status: status ?? this.status,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailure: clearLoadMoreFailure
          ? null
          : (loadMoreFailure ?? this.loadMoreFailure),
    );
  }
}
