import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine.dart';
import '../../domain/usecases/search_medicines.dart';
import 'medicine_search_state.dart';

/// Coordinates medicine search and pagination for the search screen.
///
/// The Cubit talks only to the [SearchMedicines] use case. It never imports a
/// data source, another feature, or a backend client.
class MedicineSearchCubit extends Cubit<MedicineSearchState> {
  MedicineSearchCubit({
    required SearchMedicines searchMedicines,
    this.debounceDuration = const Duration(milliseconds: 350),
    this.pageSize = SearchMedicines.defaultPageSize,
  }) : _searchMedicines = searchMedicines,
       super(const MedicineSearchState());

  final SearchMedicines _searchMedicines;
  final Duration debounceDuration;
  final int pageSize;

  Timer? _debounceTimer;
  int _requestToken = 0;

  /// Debounces keystrokes before running a new search.
  void queryChanged(String rawQuery) {
    _debounceTimer?.cancel();

    if (debounceDuration == Duration.zero) {
      unawaited(search(rawQuery));
      return;
    }

    _debounceTimer = Timer(debounceDuration, () {
      unawaited(search(rawQuery));
    });
  }

  /// Runs a fresh search and replaces the current results.
  Future<void> search(String rawQuery) async {
    _debounceTimer?.cancel();
    final normalizedQuery = _normalize(rawQuery);
    final token = ++_requestToken;

    emit(
      MedicineSearchState(
        query: normalizedQuery,
        results: const AsyncLoading<Page<Medicine>>(),
      ),
    );

    final result = await _searchMedicines(
      text: normalizedQuery.isEmpty ? null : normalizedQuery,
      pageSize: pageSize,
    );

    if (isClosed || token != _requestToken) return;

    result.fold(
      onSuccess: (page) {
        emit(
          MedicineSearchState(
            query: normalizedQuery,
            results: AsyncSuccess<Page<Medicine>>(page),
          ),
        );
      },
      onFailure: (failure) {
        emit(
          MedicineSearchState(
            query: normalizedQuery,
            results: AsyncFailure<Page<Medicine>>(failure),
          ),
        );
      },
    );
  }

  /// Loads the next opaque page and appends it to the current results.
  Future<void> loadMore() async {
    final current = state;
    final page = current.successPage;
    final cursor = current.nextCursor;
    if (page == null || cursor == null || current.isLoadingMore) return;

    final token = _requestToken;
    emit(current.copyWith(isLoadingMore: true, clearLoadMoreFailure: true));

    final result = await _searchMedicines(
      text: current.query.isEmpty ? null : current.query,
      pageCursor: cursor,
      pageSize: pageSize,
    );

    if (isClosed || token != _requestToken) return;

    result.fold(
      onSuccess: (nextPage) {
        final combined = Page<Medicine>(
          items: <Medicine>[...page.data.items, ...nextPage.items],
          nextCursor: nextPage.nextCursor,
        );
        emit(
          state.copyWith(
            results: AsyncSuccess<Page<Medicine>>(combined),
            isLoadingMore: false,
            clearLoadMoreFailure: true,
          ),
        );
      },
      onFailure: (failure) {
        emit(state.copyWith(isLoadingMore: false, loadMoreFailure: failure));
      },
    );
  }

  /// Retries the query that produced the current failure.
  Future<void> retry() => search(state.query);

  /// Clears the query and browses the full catalog.
  Future<void> clear() => search('');

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }

  static String _normalize(String value) => value.trim();
}
