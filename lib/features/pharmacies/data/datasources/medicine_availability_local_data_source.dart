import '../models/medicine_availability_model.dart';
import 'pharmacy_mock_seed_data.dart';

/// Data source contract for branch-level medicine availability observations.
abstract interface class MedicineAvailabilityLocalDataSource {
  Future<bool> medicineExists(String medicineId);

  Future<MedicineAvailabilityModel?> findAvailability(
    String medicineId,
    String pharmacyBranchId,
  );
}

/// Deterministic mock implementation of [MedicineAvailabilityLocalDataSource].
final class MockMedicineAvailabilityLocalDataSource
    implements MedicineAvailabilityLocalDataSource {
  MockMedicineAvailabilityLocalDataSource({
    DateTime? now,
    List<MedicineAvailabilityModel>? records,
    Set<String>? medicineIds,
    this.simulatedError,
  }) : _records = <String, MedicineAvailabilityModel>{
         for (final record in records ??
             buildMockAvailabilityPayloads(
               now: now,
             ).map(MedicineAvailabilityModel.fromJson))
           _key(record.medicineId, record.pharmacyBranchId): record,
       },
       _medicineIds = Set<String>.unmodifiable(
         medicineIds ?? defaultMockMedicineIds,
       );

  final Map<String, MedicineAvailabilityModel> _records;
  final Set<String> _medicineIds;

  /// Optional test/demo hook to simulate a deterministic data source failure.
  final Exception? Function()? simulatedError;

  @override
  Future<bool> medicineExists(String medicineId) async {
    _throwIfConfigured();
    return _medicineIds.contains(medicineId);
  }

  @override
  Future<MedicineAvailabilityModel?> findAvailability(
    String medicineId,
    String pharmacyBranchId,
  ) async {
    _throwIfConfigured();
    return _records[_key(medicineId, pharmacyBranchId)];
  }

  void _throwIfConfigured() {
    final error = simulatedError?.call();
    if (error != null) {
      throw error;
    }
  }

  static String _key(String medicineId, String branchId) =>
      '$medicineId::$branchId';
}
