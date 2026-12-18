import '../models/medicine_model.dart';
import 'demo_medicine_catalog.dart';

/// Feature-owned read contract for the local medicine catalog.
///
/// A future implementation may read from another approved local source without
/// changing the domain repository contract.
abstract interface class MedicineLocalDataSource {
  Future<List<MedicineModel>> fetchCatalog();
}

/// Deterministic in-memory catalog for mock/demo execution and tests.
///
/// No network, Firebase, or platform service is contacted.
final class InMemoryMedicineLocalDataSource implements MedicineLocalDataSource {
  InMemoryMedicineLocalDataSource({
    List<MedicineModel>? medicines,
    this.latency = Duration.zero,
  }) : _medicines = List<MedicineModel>.unmodifiable(
         medicines ?? demoMedicineCatalog,
       );

  final List<MedicineModel> _medicines;

  /// Optional simulated delay for demos. Defaults to zero for deterministic
  /// tests and instant local execution.
  final Duration latency;

  @override
  Future<List<MedicineModel>> fetchCatalog() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return _medicines;
  }
}
