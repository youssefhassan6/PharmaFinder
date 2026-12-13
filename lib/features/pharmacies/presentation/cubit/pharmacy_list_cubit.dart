import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/usecases/list_pharmacies_use_case.dart';
import 'pharmacy_list_state.dart';

/// Manages loading, searching, and filtering of pharmacy organizations.
final class PharmacyListCubit extends Cubit<PharmacyListState> {
  PharmacyListCubit({required ListPharmaciesUseCase listPharmacies})
    : _listPharmacies = listPharmacies,
      super(const PharmacyListState());

  final ListPharmaciesUseCase _listPharmacies;

  Future<void> loadPharmacies({String? searchQuery, bool? activeOnly}) async {
    final nextQuery = searchQuery ?? state.searchQuery;
    final nextActiveOnly = activeOnly ?? state.activeOnly;

    emit(
      state.copyWith(
        status: const AsyncLoading<List<Pharmacy>>(),
        searchQuery: nextQuery,
        activeOnly: nextActiveOnly,
      ),
    );

    final result = await _listPharmacies(
      searchText: nextQuery,
      activeOnly: nextActiveOnly,
    );

    if (isClosed) {
      return;
    }

    result.fold(
      onSuccess: (pharmacies) => emit(
        state.copyWith(status: AsyncSuccess<List<Pharmacy>>(pharmacies)),
      ),
      onFailure: (failure) => emit(
        state.copyWith(status: AsyncFailure<List<Pharmacy>>(failure)),
      ),
    );
  }

  Future<void> updateSearchQuery(String query) {
    return loadPharmacies(searchQuery: query);
  }

  Future<void> toggleActiveOnly(bool activeOnly) {
    return loadPharmacies(activeOnly: activeOnly);
  }

  Future<void> refresh() {
    return loadPharmacies();
  }
}
