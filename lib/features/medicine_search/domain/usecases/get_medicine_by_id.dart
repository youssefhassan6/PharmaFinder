import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/medicine.dart';
import '../repositories/medicine_repository.dart';

/// Loads one medicine by its opaque, system-assigned ID.
final class GetMedicineById {
  const GetMedicineById(this._repository);

  final MedicineRepository _repository;

  Future<Result<Medicine>> call(String medicineId) {
    final normalizedId = medicineId.trim();
    if (normalizedId.isEmpty) {
      return Future<Result<Medicine>>.value(
        const ResultFailure<Medicine>(
          Failure(
            'A medicine ID is required.',
            code: 'medicine_search.missing_id',
            category: FailureCategory.validation,
          ),
        ),
      );
    }

    return _repository.getById(normalizedId);
  }
}
