import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/pharmacy.dart';
import '../entities/pharmacy_branch.dart';
import '../repositories/pharmacy_repository.dart';

/// Immutable read model combining a [Pharmacy] and its [PharmacyBranch] list.
final class PharmacyDetail {
  PharmacyDetail({
    required this.pharmacy,
    required Iterable<PharmacyBranch> branches,
  }) : branches = List<PharmacyBranch>.unmodifiable(branches);

  final Pharmacy pharmacy;
  final List<PharmacyBranch> branches;
}

/// Loads a single pharmacy organization together with its branches.
final class GetPharmacyDetailUseCase {
  const GetPharmacyDetailUseCase(this._repository);

  final PharmacyRepository _repository;

  Future<Result<PharmacyDetail>> call(String pharmacyId) async {
    if (pharmacyId.trim().isEmpty) {
      return const ResultFailure<PharmacyDetail>(
        Failure(
          'Pharmacy ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }

    final pharmacyResult = await _repository.getPharmacy(pharmacyId);
    return pharmacyResult.fold(
      onFailure: ResultFailure<PharmacyDetail>.new,
      onSuccess: (pharmacy) async {
        final branchesResult = await _repository.listBranches();
        return branchesResult.fold(
          onFailure: ResultFailure<PharmacyDetail>.new,
          onSuccess: (branches) {
            final ownedBranches = branches
                .where((branch) => branch.pharmacyId == pharmacy.id)
                .toList();
            return ResultSuccess<PharmacyDetail>(
              PharmacyDetail(pharmacy: pharmacy, branches: ownedBranches),
            );
          },
        );
      },
    );
  }
}
