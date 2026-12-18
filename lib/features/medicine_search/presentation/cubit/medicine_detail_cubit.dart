import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine.dart';
import '../../domain/usecases/get_medicine_by_id.dart';
import 'medicine_detail_state.dart';

/// Loads one medicine for the detail screen.
///
/// The Cubit talks only to [GetMedicineById]. It never imports a data source,
/// another feature, or a backend client.
class MedicineDetailCubit extends Cubit<MedicineDetailState> {
  MedicineDetailCubit({required GetMedicineById getMedicineById})
    : _getMedicineById = getMedicineById,
      super(const MedicineDetailState());

  final GetMedicineById _getMedicineById;
  int _requestToken = 0;

  /// Loads the medicine for the given opaque ID.
  Future<void> load(String medicineId) async {
    final normalizedId = medicineId.trim();
    final token = ++_requestToken;

    emit(
      MedicineDetailState(
        medicineId: normalizedId,
        result: const AsyncLoading<Medicine>(),
      ),
    );

    final result = await _getMedicineById(normalizedId);

    if (isClosed || token != _requestToken) return;

    result.fold(
      onSuccess: (medicine) {
        emit(
          MedicineDetailState(
            medicineId: normalizedId,
            result: AsyncSuccess<Medicine>(medicine),
          ),
        );
      },
      onFailure: (failure) {
        emit(
          MedicineDetailState(
            medicineId: normalizedId,
            result: AsyncFailure<Medicine>(failure),
          ),
        );
      },
    );
  }

  /// Retries the most recently requested ID.
  Future<void> retry() => load(state.medicineId);
}
