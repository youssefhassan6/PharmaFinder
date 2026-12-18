import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine.dart';

/// Immutable state for the medicine search screen.
///
/// The primary search operation follows the shared [AsyncState] convention.
/// Pagination is a second, independent async operation, so it has its own
/// `isLoadingMore`/`loadMoreFailure` fields while keeping the loaded page
/// visible.
final class MedicineSearchState {
  const MedicineSearchState({
    this.query = '',
    this.results = const AsyncInitial<Page<Medicine>>(),
    this.isLoadingMore = false,
    this.loadMoreFailure,
  });

  final String query;
  final AsyncState<Page<Medicine>> results;
  final bool isLoadingMore;
  final Failure? loadMoreFailure;

  AsyncSuccess<Page<Medicine>>? get successPage {
    final current = results;
    return current is AsyncSuccess<Page<Medicine>> ? current : null;
  }

  List<Medicine> get medicines => successPage?.data.items ?? const <Medicine>[];

  String? get nextCursor => successPage?.data.nextCursor;

  bool get isLoading => results is AsyncLoading<Page<Medicine>>;

  bool get hasQuery => query.isNotEmpty;

  bool get isEmpty => successPage != null && successPage!.data.items.isEmpty;

  bool get canLoadMore => nextCursor != null && !isLoadingMore;

  MedicineSearchState copyWith({
    String? query,
    AsyncState<Page<Medicine>>? results,
    bool? isLoadingMore,
    Failure? loadMoreFailure,
    bool clearLoadMoreFailure = false,
  }) {
    return MedicineSearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailure: clearLoadMoreFailure
          ? null
          : loadMoreFailure ?? this.loadMoreFailure,
    );
  }
}
