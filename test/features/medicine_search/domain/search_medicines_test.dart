import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/search_medicines.dart';

import '../fakes.dart';

void main() {
  test('normalizes text and cursor before calling the repository', () async {
    final repository = RecordingMedicineRepository();
    final useCase = SearchMedicines(repository);

    final result = await useCase(
      text: '  Paracetamol  ',
      pageCursor: '  next-page  ',
      pageSize: 7,
    );

    expect(result, isA<ResultSuccess<Page<Medicine>>>());
    expect(repository.queries, hasLength(1));
    final query = repository.queries.single;
    expect(query.text, 'Paracetamol');
    expect(query.pageCursor, 'next-page');
    expect(query.pageSize, 7);
  });

  test('treats blank text and cursor as absent values', () async {
    final repository = RecordingMedicineRepository();
    final useCase = SearchMedicines(repository);

    await useCase(text: '   ', pageCursor: '   ');

    final query = repository.queries.single;
    expect(query.text, isNull);
    expect(query.pageCursor, isNull);
    expect(query.pageSize, SearchMedicines.defaultPageSize);
  });

  test('rejects an invalid page size without calling the repository', () async {
    final repository = RecordingMedicineRepository();
    final useCase = SearchMedicines(repository);

    final result = await useCase(pageSize: 0);

    expect(result, isA<ResultFailure<Page<Medicine>>>());
    final failure = (result as ResultFailure<Page<Medicine>>).failure;
    expect(failure.category, FailureCategory.validation);
    expect(failure.code, 'medicine_search.invalid_query');
    expect(repository.queries, isEmpty);
  });

  test('passes repository failures through unchanged', () async {
    final repository = RecordingMedicineRepository(
      onSearch: (_) => Future<Result<Page<Medicine>>>.value(
        const ResultFailure<Page<Medicine>>(testNetworkFailure),
      ),
    );
    final useCase = SearchMedicines(repository);

    final result = await useCase(text: 'paracetamol');

    expect(result, isA<ResultFailure<Page<Medicine>>>());
    expect(
      (result as ResultFailure<Page<Medicine>>).failure,
      same(testNetworkFailure),
    );
  });
}
