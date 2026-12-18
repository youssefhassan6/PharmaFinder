import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/medicine_availability_lookup.dart';
import '../entities/pharmacy.dart';
import '../entities/pharmacy_branch.dart';
import '../repositories/medicine_availability_repository.dart';
import '../repositories/pharmacy_repository.dart';

/// Immutable read model for a branch detail view with optional availability.
final class BranchDetail {
  const BranchDetail({
    required this.branch,
    required this.pharmacy,
    this.availability,
  });

  final PharmacyBranch branch;
  final Pharmacy pharmacy;
  final MedicineAvailabilityLookup? availability;
}

/// Loads a pharmacy branch, its parent organization, and optional availability.
final class GetBranchDetailUseCase {
  const GetBranchDetailUseCase({
    required PharmacyRepository pharmacyRepository,
    required MedicineAvailabilityRepository availabilityRepository,
  }) : _pharmacyRepository = pharmacyRepository,
       _availabilityRepository = availabilityRepository;

  final PharmacyRepository _pharmacyRepository;
  final MedicineAvailabilityRepository _availabilityRepository;

  Future<Result<BranchDetail>> call({
    required String pharmacyBranchId,
    String? expectedPharmacyId,
    String? medicineId,
  }) async {
    if (pharmacyBranchId.trim().isEmpty) {
      return const ResultFailure<BranchDetail>(
        Failure(
          'Branch ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }

    final branchResult = await _pharmacyRepository.getBranch(pharmacyBranchId);
    return branchResult.fold(
      onFailure: ResultFailure<BranchDetail>.new,
      onSuccess: (branch) async {
        if (expectedPharmacyId != null &&
            branch.pharmacyId != expectedPharmacyId) {
          return const ResultFailure<BranchDetail>(
            Failure(
              'Branch does not belong to the requested pharmacy.',
              category: FailureCategory.notFound,
            ),
          );
        }

        final pharmacyResult = await _pharmacyRepository.getPharmacy(
          branch.pharmacyId,
        );
        return pharmacyResult.fold(
          onFailure: ResultFailure<BranchDetail>.new,
          onSuccess: (pharmacy) async {
            final trimmedMedicineId = medicineId?.trim();
            if (trimmedMedicineId == null || trimmedMedicineId.isEmpty) {
              return ResultSuccess<BranchDetail>(
                BranchDetail(branch: branch, pharmacy: pharmacy),
              );
            }

            final availabilityResult = await _availabilityRepository
                .getAvailability(trimmedMedicineId, branch.id);
            return availabilityResult.fold(
              onFailure: ResultFailure<BranchDetail>.new,
              onSuccess: (lookup) => ResultSuccess<BranchDetail>(
                BranchDetail(
                  branch: branch,
                  pharmacy: pharmacy,
                  availability: lookup,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
