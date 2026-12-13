import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine_availability_lookup.dart';
import '../../domain/usecases/get_branch_detail_use_case.dart';
import '../../domain/usecases/get_medicine_availability_use_case.dart';
import 'branch_detail_state.dart';

/// Manages loading a [PharmacyBranch] detail view and checking medicine availability.
final class BranchDetailCubit extends Cubit<BranchDetailState> {
  BranchDetailCubit({
    required GetBranchDetailUseCase getBranchDetail,
    required GetMedicineAvailabilityUseCase getMedicineAvailability,
  }) : _getBranchDetail = getBranchDetail,
       _getMedicineAvailability = getMedicineAvailability,
       super(const BranchDetailState());

  final GetBranchDetailUseCase _getBranchDetail;
  final GetMedicineAvailabilityUseCase _getMedicineAvailability;

  Future<void> load({
    required String pharmacyBranchId,
    String? expectedPharmacyId,
    String? medicineId,
  }) async {
    final trimmedMedicineId = medicineId?.trim();
    final effectiveMedicineId =
        (trimmedMedicineId == null || trimmedMedicineId.isEmpty)
        ? null
        : trimmedMedicineId;

    emit(
      state.copyWith(
        pharmacyBranchId: pharmacyBranchId,
        expectedPharmacyId: expectedPharmacyId,
        medicineId: effectiveMedicineId,
        clearMedicineId: effectiveMedicineId == null,
        status: const AsyncLoading<BranchDetail>(),
        clearAvailabilityLookup: effectiveMedicineId == null,
        availabilityLookupStatus: effectiveMedicineId == null
            ? null
            : const AsyncLoading<MedicineAvailabilityLookup>(),
      ),
    );

    final result = await _getBranchDetail(
      pharmacyBranchId: pharmacyBranchId,
      expectedPharmacyId: expectedPharmacyId,
      medicineId: effectiveMedicineId,
    );

    if (isClosed) {
      return;
    }

    result.fold(
      onSuccess: (detail) => emit(
        state.copyWith(
          status: AsyncSuccess<BranchDetail>(detail),
          availabilityLookupStatus: detail.availability == null
              ? null
              : AsyncSuccess<MedicineAvailabilityLookup>(detail.availability!),
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          status: AsyncFailure<BranchDetail>(failure),
          clearAvailabilityLookup: true,
        ),
      ),
    );
  }

  Future<void> checkMedicineAvailability(String medicineId) async {
    final trimmed = medicineId.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          clearMedicineId: true,
          clearAvailabilityLookup: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        medicineId: trimmed,
        availabilityLookupStatus:
            const AsyncLoading<MedicineAvailabilityLookup>(),
      ),
    );

    final result = await _getMedicineAvailability(
      medicineId: trimmed,
      pharmacyBranchId: state.pharmacyBranchId,
    );

    if (isClosed) {
      return;
    }

    result.fold(
      onSuccess: (lookup) => emit(
        state.copyWith(
          availabilityLookupStatus:
              AsyncSuccess<MedicineAvailabilityLookup>(lookup),
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          availabilityLookupStatus:
              AsyncFailure<MedicineAvailabilityLookup>(failure),
        ),
      ),
    );
  }

  void clearMedicineAvailability() {
    emit(
      state.copyWith(
        clearMedicineId: true,
        clearAvailabilityLookup: true,
      ),
    );
  }

  Future<void> refresh() {
    return load(
      pharmacyBranchId: state.pharmacyBranchId,
      expectedPharmacyId: state.expectedPharmacyId,
      medicineId: state.medicineId,
    );
  }
}
