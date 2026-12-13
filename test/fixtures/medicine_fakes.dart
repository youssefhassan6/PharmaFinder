import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine_query.dart';
import 'package:pharma_finder/features/medicine_search/domain/repositories/medicine_repository.dart';

List<Medicine> buildMedicineFixtures() => <Medicine>[
  Medicine(
    id: 'medicine-1',
    displayName: 'Paracetamol 500 mg',
    genericName: 'Paracetamol',
    strength: '500 mg',
    dosageForm: 'Tablet',
    requiresPrescription: false,
  ),
  Medicine(
    id: 'medicine-2',
    displayName: 'Amoxicillin 250 mg',
    genericName: 'Amoxicillin',
    strength: '250 mg',
    dosageForm: 'Capsule',
    requiresPrescription: true,
  ),
];

class FakeMedicineRepository implements MedicineRepository {
  FakeMedicineRepository({List<Medicine>? medicines})
    : _medicines = List<Medicine>.unmodifiable(
        medicines ?? buildMedicineFixtures(),
      );

  final List<Medicine> _medicines;

  @override
  Future<Result<Medicine>> getById(String medicineId) async {
    for (final medicine in _medicines) {
      if (medicine.id == medicineId) {
        return ResultSuccess(medicine);
      }
    }
    return const ResultFailure(
      Failure('Medicine was not found.', category: FailureCategory.notFound),
    );
  }

  @override
  Future<Result<Page<Medicine>>> search(MedicineQuery query) async {
    final text = query.text?.toLowerCase();
    final matches = _medicines.where((medicine) {
      if (text == null) return true;
      return medicine.displayName.toLowerCase().contains(text) ||
          (medicine.genericName?.toLowerCase().contains(text) ?? false);
    }).toList();
    return ResultSuccess(Page<Medicine>(items: matches.take(query.pageSize)));
  }
}
