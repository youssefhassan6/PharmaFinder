import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/usecases/get_pharmacy_detail_use_case.dart';
import 'pharmacy_detail_state.dart';

/// Manages loading and filtering branches for a specific [Pharmacy].
final class PharmacyDetailCubit extends Cubit<PharmacyDetailState> {
  PharmacyDetailCubit({required GetPharmacyDetailUseCase getPharmacyDetail})
    : _getPharmacyDetail = getPharmacyDetail,
      super(const PharmacyDetailState());

  final GetPharmacyDetailUseCase _getPharmacyDetail;

  Future<void> load(String pharmacyId) async {
    emit(
      state.copyWith(
        pharmacyId: pharmacyId,
        status: const AsyncLoading<PharmacyDetail>(),
      ),
    );

    final result = await _getPharmacyDetail(pharmacyId);
    if (isClosed) {
      return;
    }

    result.fold(
      onSuccess: (detail) => emit(
        state.copyWith(status: AsyncSuccess<PharmacyDetail>(detail)),
      ),
      onFailure: (failure) => emit(
        state.copyWith(status: AsyncFailure<PharmacyDetail>(failure)),
      ),
    );
  }

  void updateBranchQuery(String query) {
    emit(state.copyWith(branchQuery: query));
  }

  void toggleActiveBranchesOnly(bool activeOnly) {
    emit(state.copyWith(activeBranchesOnly: activeOnly));
  }

  Future<void> refresh() {
    return load(state.pharmacyId);
  }
}
