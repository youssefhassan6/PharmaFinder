import '../../../../core/error/failure.dart';
import '../models/pharmacy_branch_model.dart';
import '../models/pharmacy_model.dart';
import 'pharmacy_mock_seed_data.dart';

/// Exception thrown by a pharmacy data source with a mapped [FailureCategory].
final class PharmacyDataSourceException implements Exception {
  const PharmacyDataSourceException(
    this.message, {
    required this.category,
    this.code,
  });

  final String message;
  final FailureCategory category;
  final String? code;
}

/// Local or remote data source contract for pharmacy organizations and branches.
abstract interface class PharmacyLocalDataSource {
  Future<List<PharmacyModel>> getPharmacies();

  Future<PharmacyModel?> findPharmacyById(String pharmacyId);

  Future<List<PharmacyBranchModel>> getBranches();

  Future<PharmacyBranchModel?> findBranchById(String pharmacyBranchId);
}

/// Deterministic in-memory/mock implementation of [PharmacyLocalDataSource].
final class MockPharmacyLocalDataSource implements PharmacyLocalDataSource {
  MockPharmacyLocalDataSource({
    List<PharmacyModel>? pharmacies,
    List<PharmacyBranchModel>? branches,
    this.simulatedError,
  }) : _pharmacies = List<PharmacyModel>.unmodifiable(
         pharmacies ??
             buildMockPharmacyPayloads().map(PharmacyModel.fromJson),
       ),
       _branches = List<PharmacyBranchModel>.unmodifiable(
         branches ??
             buildMockBranchPayloads().map(PharmacyBranchModel.fromJson),
       );

  final List<PharmacyModel> _pharmacies;
  final List<PharmacyBranchModel> _branches;

  /// Optional test/demo hook to simulate a deterministic data source failure.
  final Exception? Function()? simulatedError;

  @override
  Future<List<PharmacyModel>> getPharmacies() async {
    _throwIfConfigured();
    return _pharmacies;
  }

  @override
  Future<PharmacyModel?> findPharmacyById(String pharmacyId) async {
    _throwIfConfigured();
    for (final pharmacy in _pharmacies) {
      if (pharmacy.id == pharmacyId) {
        return pharmacy;
      }
    }
    return null;
  }

  @override
  Future<List<PharmacyBranchModel>> getBranches() async {
    _throwIfConfigured();
    return _branches;
  }

  @override
  Future<PharmacyBranchModel?> findBranchById(String pharmacyBranchId) async {
    _throwIfConfigured();
    for (final branch in _branches) {
      if (branch.id == pharmacyBranchId) {
        return branch;
      }
    }
    return null;
  }

  void _throwIfConfigured() {
    final error = simulatedError?.call();
    if (error != null) {
      throw error;
    }
  }
}
