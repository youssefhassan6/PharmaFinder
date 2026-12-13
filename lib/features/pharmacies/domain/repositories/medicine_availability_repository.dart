import '../../../../core/error/result.dart';
import '../entities/medicine_availability_lookup.dart';
import '../entities/nearby_medicine_availability.dart';

abstract interface class MedicineAvailabilityRepository {
  Future<Result<MedicineAvailabilityLookup>> getAvailability(
    String medicineId,
    String pharmacyBranchId,
  );

  Future<Result<List<MedicineAvailabilityLookup>>> listAvailability(
    String medicineId,
    List<String>? branchIds,
  );

  Future<Result<Page<NearbyMedicineAvailabilityResult>>>
  findNearbyMedicineAvailability(NearbyMedicineAvailabilityQuery query);
}
