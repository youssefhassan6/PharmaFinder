import '../../../../core/error/result.dart';
import '../entities/pharmacy.dart';
import '../entities/pharmacy_branch.dart';
import '../entities/pharmacy_filters.dart';

abstract interface class PharmacyRepository {
  Future<Result<List<Pharmacy>>> listPharmacies({PharmacyFilter? filter});

  Future<Result<Pharmacy>> getPharmacy(String pharmacyId);

  Future<Result<List<PharmacyBranch>>> listBranches({BranchFilter? filter});

  Future<Result<PharmacyBranch>> getBranch(String pharmacyBranchId);
}
