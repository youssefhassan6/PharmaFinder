import '../../../../core/error/result.dart';
import '../entities/medicine.dart';
import '../entities/medicine_query.dart';

abstract interface class MedicineRepository {
  Future<Result<Page<Medicine>>> search(MedicineQuery query);

  Future<Result<Medicine>> getById(String medicineId);
}
