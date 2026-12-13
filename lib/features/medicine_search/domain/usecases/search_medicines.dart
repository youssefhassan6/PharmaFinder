import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/medicine.dart';
import '../entities/medicine_query.dart';
import '../repositories/medicine_repository.dart';

/// Validates and normalizes a medicine search at the domain boundary.
final class SearchMedicines {
  const SearchMedicines(this._repository);

  static const int defaultPageSize = 20;

  final MedicineRepository _repository;

  Future<Result<Page<Medicine>>> call({
    String? text,
    String? pageCursor,
    int pageSize = defaultPageSize,
  }) async {
    try {
      final query = MedicineQuery(
        text: _normalize(text),
        pageCursor: _normalize(pageCursor),
        pageSize: pageSize,
      );
      return await _repository.search(query);
    } on ArgumentError {
      return const ResultFailure<Page<Medicine>>(
        Failure(
          'The search request is invalid.',
          code: 'medicine_search.invalid_query',
          category: FailureCategory.validation,
        ),
      );
    }
  }

  static String? _normalize(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
