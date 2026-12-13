import '../../../../core/error/result.dart';
import '../entities/pharmacy_branch.dart';
import '../entities/pharmacy_filters.dart';
import '../repositories/pharmacy_repository.dart';

/// Lists pharmacy branches with optional text, organization, and active filtering.
final class ListBranchesUseCase {
  const ListBranchesUseCase(this._repository);

  final PharmacyRepository _repository;

  Future<Result<List<PharmacyBranch>>> call({
    String? searchText,
    String? pharmacyId,
    bool activeOnly = false,
  }) async {
    final normalized = searchText?.trim();
    final filter = (normalized == null || normalized.isEmpty)
        ? null
        : BranchFilter(text: normalized);

    final result = await _repository.listBranches(filter: filter);
    return result.fold(
      onSuccess: (branches) {
        final filtered = branches.where((branch) {
          if (pharmacyId != null && branch.pharmacyId != pharmacyId) {
            return false;
          }
          if (activeOnly && !branch.isActive) {
            return false;
          }
          return true;
        });
        return ResultSuccess<List<PharmacyBranch>>(
          List<PharmacyBranch>.unmodifiable(filtered),
        );
      },
      onFailure: ResultFailure<List<PharmacyBranch>>.new,
    );
  }
}
