import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/medicine_availability_lookup.dart';
import '../repositories/medicine_availability_repository.dart';

/// Looks up branch-level availability status for a medicine.
final class GetMedicineAvailabilityUseCase {
  const GetMedicineAvailabilityUseCase(this._repository);

  final MedicineAvailabilityRepository _repository;

  Future<Result<MedicineAvailabilityLookup>> call({
    required String medicineId,
    required String pharmacyBranchId,
  }) {
    if (medicineId.trim().isEmpty || pharmacyBranchId.trim().isEmpty) {
      return Future<Result<MedicineAvailabilityLookup>>.value(
        const ResultFailure<MedicineAvailabilityLookup>(
          Failure(
            'Medicine ID and branch ID must not be blank.',
            category: FailureCategory.validation,
          ),
        ),
      );
    }
    return _repository.getAvailability(medicineId.trim(), pharmacyBranchId.trim());
  }
}
