import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/location.dart';
import '../entities/nearby_medicine_availability.dart';
import '../repositories/medicine_availability_repository.dart';

/// Searches nearby active branches with combined medicine availability lookups.
final class FindNearbyMedicineAvailabilityUseCase {
  const FindNearbyMedicineAvailabilityUseCase(this._repository);

  final MedicineAvailabilityRepository _repository;

  Future<Result<Page<NearbyMedicineAvailabilityResult>>> call({
    required String medicineId,
    required double latitude,
    required double longitude,
    required double radiusMeters,
    String? pageCursor,
    required int pageSize,
  }) async {
    final NearbyMedicineAvailabilityQuery query;
    try {
      query = NearbyMedicineAvailabilityQuery(
        medicineId: medicineId.trim(),
        customerLocation: Location(latitude: latitude, longitude: longitude),
        radiusMeters: radiusMeters,
        pageCursor: pageCursor?.trim().isEmpty == true ? null : pageCursor,
        pageSize: pageSize,
      );
    } on ArgumentError catch (error) {
      return ResultFailure<Page<NearbyMedicineAvailabilityResult>>(
        Failure(
          error.message?.toString() ?? 'Invalid nearby availability query.',
          category: FailureCategory.validation,
        ),
      );
    }

    return _repository.findNearbyMedicineAvailability(query);
  }
}
