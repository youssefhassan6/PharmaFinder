import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/entities/pharmacy_branch.dart';
import '../../domain/entities/pharmacy_filters.dart';
import '../../domain/repositories/pharmacy_repository.dart';
import '../datasources/pharmacy_local_data_source.dart';
import 'pharmacy_failure_mapper.dart';

/// Mock/local implementation of [PharmacyRepository].
final class PharmacyRepositoryImpl implements PharmacyRepository {
  PharmacyRepositoryImpl({required PharmacyLocalDataSource localDataSource})
    : _localDataSource = localDataSource;

  final PharmacyLocalDataSource _localDataSource;

  @override
  Future<Result<List<Pharmacy>>> listPharmacies({
    PharmacyFilter? filter,
  }) async {
    try {
      final models = await _localDataSource.getPharmacies();
      final pharmacies = models.map((model) => model.toEntity());
      final query = filter?.text?.trim().toLowerCase();
      if (query == null || query.isEmpty) {
        return ResultSuccess<List<Pharmacy>>(
          List<Pharmacy>.unmodifiable(pharmacies),
        );
      }

      final filtered = pharmacies
          .where(
            (pharmacy) =>
                pharmacy.displayName.toLowerCase().contains(query) ||
                (pharmacy.description?.toLowerCase().contains(query) ?? false),
          )
          .toList();
      return ResultSuccess<List<Pharmacy>>(
        List<Pharmacy>.unmodifiable(filtered),
      );
    } catch (error) {
      return ResultFailure<List<Pharmacy>>(mapPharmacyError(error));
    }
  }

  @override
  Future<Result<Pharmacy>> getPharmacy(String pharmacyId) async {
    if (pharmacyId.trim().isEmpty) {
      return const ResultFailure<Pharmacy>(
        Failure(
          'Pharmacy ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }
    try {
      final model = await _localDataSource.findPharmacyById(pharmacyId);
      if (model == null) {
        return const ResultFailure<Pharmacy>(
          Failure('Pharmacy was not found.', category: FailureCategory.notFound),
        );
      }
      return ResultSuccess<Pharmacy>(model.toEntity());
    } catch (error) {
      return ResultFailure<Pharmacy>(mapPharmacyError(error));
    }
  }

  @override
  Future<Result<List<PharmacyBranch>>> listBranches({
    BranchFilter? filter,
  }) async {
    try {
      final models = await _localDataSource.getBranches();
      final branches = models.map((model) => model.toEntity());
      final query = filter?.text?.trim().toLowerCase();
      if (query == null || query.isEmpty) {
        return ResultSuccess<List<PharmacyBranch>>(
          List<PharmacyBranch>.unmodifiable(branches),
        );
      }

      final filtered = branches
          .where(
            (branch) =>
                branch.displayName.toLowerCase().contains(query) ||
                branch.addressLabel.toLowerCase().contains(query),
          )
          .toList();
      return ResultSuccess<List<PharmacyBranch>>(
        List<PharmacyBranch>.unmodifiable(filtered),
      );
    } catch (error) {
      return ResultFailure<List<PharmacyBranch>>(mapPharmacyError(error));
    }
  }

  @override
  Future<Result<PharmacyBranch>> getBranch(String pharmacyBranchId) async {
    if (pharmacyBranchId.trim().isEmpty) {
      return const ResultFailure<PharmacyBranch>(
        Failure(
          'Branch ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }
    try {
      final model = await _localDataSource.findBranchById(pharmacyBranchId);
      if (model == null) {
        return const ResultFailure<PharmacyBranch>(
          Failure('Branch was not found.', category: FailureCategory.notFound),
        );
      }
      return ResultSuccess<PharmacyBranch>(model.toEntity());
    } catch (error) {
      return ResultFailure<PharmacyBranch>(mapPharmacyError(error));
    }
  }
}
